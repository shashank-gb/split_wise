import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:split_wise/firebase/activity_service.dart';
import 'package:split_wise/models/activity.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/utils/identity_helper.dart';
import 'package:split_wise/utils/invite_code_helper.dart';

class GroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Fetches an invite code document from Firestore (`invites/{code}`)
  Future<DocumentSnapshot?> fetchInviteCodeDoc(String codeStr) async {
    final cleanCode = codeStr.trim().toUpperCase();
    if (cleanCode.length != 6) return null;

    final docSnap = await _firestore.collection('invites').doc(cleanCode).get();
    return docSnap.exists ? docSnap : null;
  }

  /// Claims a pending membership using a valid invite code document in a single WriteBatch
  Future<void> claimPendingMemberWithCode(DocumentSnapshot inviteDocSnap) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final data = inviteDocSnap.data() as Map<String, dynamic>;
    final String code = data['co'] ?? data['code'] ?? inviteDocSnap.id;
    final String groupId = data['g'] ?? data['groupId'] ?? '';
    final String pendingMemberId = data['pm'] ?? data['pendingMemberId'] ?? '';
    final String pendingName = data['pn'] ?? data['pendingName'] ?? 'Member';

    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    if (!groupDoc.exists) throw Exception('Group no longer exists');

    final group = Group.fromMap(groupDoc.data()!, groupDoc.id);

    // Guard: user already joined
    if (group.memberIds.contains(user.uid) || group.members.containsKey(user.uid)) {
      throw Exception('You have already joined this group');
    }

    final batch = _firestore.batch();

    // 1. Update group.memberIds (compact key 'mi')
    final updatedMemberIds = List<String>.from(group.memberIds);
    updatedMemberIds.remove(pendingMemberId);
    if (!updatedMemberIds.contains(user.uid)) {
      updatedMemberIds.add(user.uid);
    }

    // 2. Remove token from group.pendingTokens (compact key 'pt')
    final updatedPendingTokens = List<String>.from(group.pendingTokens);
    final claimedMember = group.members[pendingMemberId];
    if (claimedMember?.inviteToken != null) {
      updatedPendingTokens.remove(claimedMember!.inviteToken);
    }

    // 3. Update group.members map (compact key 'm', preserve custom displayName & store linkedAccountName)
    final updatedMembers = Map<String, GroupMember>.from(group.members);
    final existingMember = updatedMembers.remove(pendingMemberId);
    final customName = (existingMember != null && existingMember.displayName.isNotEmpty)
        ? existingMember.displayName
        : (user.displayName ?? pendingName);

    updatedMembers[user.uid] = GroupMember(
      displayName: customName,
      isClaimed: true,
      photoUrl: user.photoURL,
      linkedAccountName: user.displayName,
    );

    batch.update(_firestore.collection('groups').doc(group.id), {
      'mi': updatedMemberIds,
      'pt': updatedPendingTokens,
      'm': updatedMembers.map((key, val) => MapEntry(key, val.toMap())),
    });

    // 4. Update expenses replacing pendingMemberId -> user.uid (compact keys 'g', 'p', 's')
    final expensesSnap = await _firestore
        .collection('expenses')
        .where('g', isEqualTo: group.id)
        .get();

    for (final expDoc in expensesSnap.docs) {
      final expData = expDoc.data();
      final String paidById = expData['p'] ?? expData['paidById'] ?? '';
      final rawSplitsData = expData['s'] ?? expData['splits'] ?? {};
      final Map<String, dynamic> rawSplits = Map<String, dynamic>.from(rawSplitsData);

      bool expNeedsUpdate = false;
      String newPaidById = paidById;
      final Map<String, dynamic> newSplits = {};

      if (paidById == pendingMemberId) {
        newPaidById = user.uid;
        expNeedsUpdate = true;
      }

      rawSplits.forEach((mId, share) {
        if (mId == pendingMemberId) {
          newSplits[user.uid] = share;
          expNeedsUpdate = true;
        } else {
          newSplits[mId] = share;
        }
      });

      if (expNeedsUpdate) {
        batch.update(expDoc.reference, {
          'p': newPaidById,
          's': newSplits,
        });
      }
    }

    // 5. Delete invites/{code} document so code cannot be reused
    batch.delete(_firestore.collection('invites').doc(code));

    await batch.commit();

    await ActivityService().logActivity(
      title: 'Member Joined',
      description: '${user.displayName ?? "User"} joined group "${group.name}" using invite code',
      type: ActivityType.groupUpdate,
      groupId: group.id,
      groupName: group.name,
      actorId: user.uid,
      actorName: user.displayName,
    );
  }

  /// Helper to resolve a member by email or phone against the `users` collection,
  /// attaching their real `uid` if registered, or generating a `pending_<uuid>` if unclaimed.
  Future<MapEntry<String, GroupMember>> resolveOrBuildMember({
    required String displayName,
    String? email,
    String? phone,
  }) async {
    final eToken = IdentityHelper.emailToken(email);
    final pToken = IdentityHelper.phoneToken(phone);
    final token = eToken ?? pToken;

    if (token != null) {
      final query = await _firestore
          .collection('users')
          .where('lt', arrayContains: token)
          .get();

      if (query.docs.isNotEmpty) {
        final userDoc = query.docs.first;
        final userData = userDoc.data();
        return MapEntry(
          userDoc.id,
          GroupMember(
            displayName: userData['dn'] ?? userData['displayName'] ?? userData['name'] ?? displayName,
            isClaimed: true,
            photoUrl: userData['pu'] ?? userData['photoUrl'] as String?,
            linkedAccountName: userData['dn'] ?? userData['displayName'] as String?,
          ),
        );
      }
    }

    final pendingId = IdentityHelper.newPendingId();
    return MapEntry(
      pendingId,
      GroupMember(
        displayName: displayName,
        isClaimed: false,
        inviteToken: token,
      ),
    );
  }

  /// Create a new group with immutable member IDs, token auto-discovery, and WriteBatch invite codes
  Future<String> createGroup({
    required String name,
    required GroupType type,
    Map<String, GroupMember>? initialMembersMap,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final creatorEntry = MapEntry(
      user.uid,
      GroupMember(
        displayName: user.displayName ?? 'You',
        isClaimed: true,
        photoUrl: user.photoURL,
        linkedAccountName: user.displayName,
      ),
    );

    final finalMembersMap = <String, GroupMember>{creatorEntry.key: creatorEntry.value};
    if (initialMembersMap != null) {
      finalMembersMap.addAll(initialMembersMap);
    }

    final groupDocRef = _firestore.collection('groups').doc();
    final batch = _firestore.batch();
    final pendingTokens = <String>[];
    final updatedMembersMap = <String, GroupMember>{};

    for (final entry in finalMembersMap.entries) {
      final memberId = entry.key;
      var member = entry.value;

      if (!member.isClaimed) {
        final code = InviteCodeHelper.generateInviteCode();
        member = member.copyWith(inviteCode: code);

        if (member.inviteToken != null) {
          pendingTokens.add(member.inviteToken!);
        }

        // Write invites/{code} document in the same WriteBatch (compact keys co, g, pm, gn, pn, cb, ca)
        batch.set(_firestore.collection('invites').doc(code), {
          'co': code,
          'g': groupDocRef.id,
          'pm': memberId,
          'gn': name,
          'pn': member.displayName,
          'cb': user.uid,
          'ca': FieldValue.serverTimestamp(),
        });
      }

      updatedMembersMap[memberId] = member;
    }

    final memberIds = updatedMembersMap.keys.toList();

    final newGroup = Group(
      id: groupDocRef.id,
      name: name,
      type: type,
      createdById: user.uid,
      createdAt: DateTime.now(),
      memberIds: memberIds,
      pendingTokens: pendingTokens,
      members: updatedMembersMap,
      txCount: 0,
    );

    // Save group document in the same WriteBatch (compact keys n, ty, cb, ca, mi, pt, m, tc)
    batch.set(groupDocRef, newGroup.toMap());

    await batch.commit();

    await ActivityService().logActivity(
      title: 'Group Created',
      description: '${user.displayName ?? "User"} created group "$name"',
      type: ActivityType.groupCreate,
      groupId: groupDocRef.id,
      groupName: name,
      actorId: user.uid,
      actorName: user.displayName,
    );

    return groupDocRef.id;
  }

  /// Update ONLY metadata fields (name, type) on a group
  Future<void> updateGroupMetadata({
    required String groupId,
    required String name,
    required GroupType type,
  }) async {
    final user = _auth.currentUser;
    await _firestore.collection('groups').doc(groupId).update({
      'n': name,
      'ty': type.toString().split('.').last,
    });

    await ActivityService().logActivity(
      title: 'Group Updated',
      description: '${user?.displayName ?? "User"} updated settings for group "$name"',
      type: ActivityType.groupUpdate,
      groupId: groupId,
      groupName: name,
      actorId: user?.uid ?? 'user',
      actorName: user?.displayName,
    );
  }

  /// Full group update (used for membership changes & generating/deleting invite codes in WriteBatch)
  Future<void> updateGroup({
    required String groupId,
    required String name,
    required GroupType type,
    required Map<String, GroupMember> membersMap,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    if (!groupDoc.exists) throw Exception('Group does not exist');

    final existingGroup = Group.fromMap(groupDoc.data()!, groupDoc.id);

    final batch = _firestore.batch();
    final updatedMembersMap = <String, GroupMember>{};
    final pendingTokens = <String>[];

    // 1. Process updated members Map (generate invites/{code} in WriteBatch for new/existing unclaimed members)
    for (final entry in membersMap.entries) {
      final memberId = entry.key;
      var member = entry.value;

      if (!member.isClaimed) {
        String code = member.inviteCode ?? '';
        if (code.isEmpty) {
          code = InviteCodeHelper.generateInviteCode();
          member = member.copyWith(inviteCode: code);
        }

        if (member.inviteToken != null) {
          pendingTokens.add(member.inviteToken!);
        }

        // Set/update invites/{code} doc in WriteBatch (compact keys co, g, pm, gn, pn, cb, ca)
        batch.set(_firestore.collection('invites').doc(code), {
          'co': code,
          'g': groupId,
          'pm': memberId,
          'gn': name,
          'pn': member.displayName,
          'cb': user.uid,
          'ca': FieldValue.serverTimestamp(),
        });
      }

      updatedMembersMap[memberId] = member;
    }

    // 2. Process removed unclaimed members (delete their invites/{code} doc in WriteBatch)
    existingGroup.members.forEach((mId, oldMember) {
      if (!oldMember.isClaimed && oldMember.inviteCode != null && !updatedMembersMap.containsKey(mId)) {
        batch.delete(_firestore.collection('invites').doc(oldMember.inviteCode!));
      }
    });

    final memberIds = updatedMembersMap.keys.toList();

    // 3. Update group document in WriteBatch (compact keys n, ty, mi, pt, m)
    batch.update(_firestore.collection('groups').doc(groupId), {
      'n': name,
      'ty': type.toString().split('.').last,
      'mi': memberIds,
      'pt': pendingTokens,
      'm': updatedMembersMap.map((key, val) => MapEntry(key, val.toMap())),
    });

    await batch.commit();

    await ActivityService().logActivity(
      title: 'Group Updated',
      description: '${user.displayName} updated settings for group "$name"',
      type: ActivityType.groupUpdate,
      groupId: groupId,
      groupName: name,
      actorId: user.uid,
      actorName: user.displayName,
    );
  }

  /// Remove a specific member from a group
  Future<void> removeMemberFromGroup(String groupId, String memberId) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    if (!groupDoc.exists) return;

    final group = Group.fromMap(groupDoc.data()!, groupDoc.id);
    final updatedMembers = Map<String, GroupMember>.from(group.members);
    final removedMember = updatedMembers.remove(memberId);

    final updatedMemberIds = List<String>.from(group.memberIds);
    updatedMemberIds.remove(memberId);

    final updatedPendingTokens = List<String>.from(group.pendingTokens);
    if (removedMember?.inviteToken != null) {
      updatedPendingTokens.remove(removedMember!.inviteToken);
    }

    final batch = _firestore.batch();
    batch.update(_firestore.collection('groups').doc(groupId), {
      'mi': updatedMemberIds,
      'pt': updatedPendingTokens,
      'm': updatedMembers.map((key, val) => MapEntry(key, val.toMap())),
    });

    if (removedMember != null && !removedMember.isClaimed && removedMember.inviteCode != null) {
      batch.delete(_firestore.collection('invites').doc(removedMember.inviteCode!));
    }

    await batch.commit();
  }

  Future<void> deleteGroup(String groupId) async {
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final groupName = groupDoc.data()?['n'] ?? groupDoc.data()?['name'] ?? 'Group';

    final batch = _firestore.batch();
    batch.delete(_firestore.collection('groups').doc(groupId));

    final expensesSnap = await _firestore
        .collection('expenses')
        .where('g', isEqualTo: groupId)
        .get();

    for (final doc in expensesSnap.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();

    final user = _auth.currentUser;
    await ActivityService().logActivity(
      title: 'Group Deleted',
      description: '${user?.displayName ?? "User"} deleted group "$groupName"',
      type: ActivityType.groupDelete,
      groupId: groupId,
      groupName: groupName,
      actorId: user?.uid ?? 'user',
      actorName: user?.displayName,
    );
  }

  String groupTypeToString(GroupType type) {
    return type.toString().split('.').last;
  }

  // Get all groups for current user by memberIds arrayContains user.uid (compact key 'mi')
  Stream<List<Group>> getGroups() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    return _firestore
        .collection('groups')
        .where('mi', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Group.fromMap(doc.data(), doc.id))
        .toList());
  }

  // Add members to group
  Future<void> addMembersToGroup(String groupId, Map<String, GroupMember> newMembersMap) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    if (!groupDoc.exists) throw Exception('Group does not exist');

    final group = Group.fromMap(groupDoc.data()!, groupDoc.id);
    final updatedMembersMap = Map<String, GroupMember>.from(group.members);
    updatedMembersMap.addAll(newMembersMap);

    await updateGroup(
      groupId: groupId,
      name: group.name,
      type: group.type,
      membersMap: updatedMembersMap,
    );
  }

  // Get stream of group details by groupId
  Stream<Group?> getGroupStream(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .snapshots()
        .map((doc) => doc.exists ? Group.fromMap(doc.data()!, doc.id) : null);
  }

  // Get stream of members for a specific group by groupName or groupId
  Stream<Map<String, GroupMember>> getGroupMembersByGroupId(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .snapshots()
        .map((doc) => doc.exists ? Group.fromMap(doc.data()!, doc.id).members : {});
  }

  Stream<List<GroupMember>> getGroupMembersByGroupName(String groupName) {
    return _firestore
        .collection('groups')
        .where('n', isEqualTo: groupName)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Group.fromMap(doc.data(), doc.id))
        .expand((group) => group.membersList)
        .toList());
  }

  // Get all members from all groups of current user (as friends)
  Future<Map<String, GroupMember>> getAllMembersFromAllGroupsAsFriends() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return {};

      final String currentUserId = currentUser.uid;
      final Map<String, GroupMember> friends = {};

      final groupsQuery = await _firestore
          .collection('groups')
          .where('mi', arrayContains: currentUserId)
          .get();

      for (final groupDoc in groupsQuery.docs) {
        final group = Group.fromMap(groupDoc.data(), groupDoc.id);
        group.members.forEach((id, member) {
          if (id != currentUserId) {
            friends[id] = member;
          }
        });
      }

      return friends;
    } catch (e) {
      debugPrint('Error getting friends from groups: $e');
      return {};
    }
  }
}
