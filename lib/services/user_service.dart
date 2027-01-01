import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:split_wise/firebase/activity_service.dart';
import 'package:split_wise/models/activity.dart';
import 'package:split_wise/models/app_user.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/utils/identity_helper.dart';

class UserService {
  static final UserService instance = UserService._();
  UserService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  /// Updates the user's `displayName` in Firestore (`users/{uid}`),
  /// updates FirebaseAuth user profile (best-effort),
  /// and propagates the new name across all user groups using Firestore dot-notation in a WriteBatch.
  Future<void> updateDisplayName(String uid, String newName) async {
    try {
      final trimmedName = newName.trim();
      if (trimmedName.isEmpty) throw Exception('Name cannot be empty');

      // 1. Update users/{uid} document with compact keys (dn, ua)
      await _firestore.collection('users').doc(uid).update({
        'dn': trimmedName,
        'ua': FieldValue.serverTimestamp(),
      });

      // 2. Best-effort update FirebaseAuth user profile
      final fbUser = _auth.currentUser;
      if (fbUser != null && fbUser.uid == uid) {
        await fbUser.updateDisplayName(trimmedName).catchError((e) {
          debugPrint('IdentityDebug: FirebaseAuth updateDisplayName ignored error: $e');
        });
      }

      // 3. Query all groups where memberIds arrayContains uid (compact key 'mi')
      final groupsQuery = await _firestore
          .collection('groups')
          .where('mi', arrayContains: uid)
          .get();

      if (groupsQuery.docs.isNotEmpty) {
        final batch = _firestore.batch();
        for (final doc in groupsQuery.docs) {
          batch.update(doc.reference, {
            'm.$uid.dn': trimmedName,
            'm.$uid.ln': trimmedName,
          });
        }
        await batch.commit();
        debugPrint('IdentityDebug: Successfully propagated displayName update for $uid across ${groupsQuery.docs.length} groups');
      }

      // 4. Update memory cache
      if (_currentUser != null && _currentUser!.uid == uid) {
        final snap = await _firestore.collection('users').doc(uid).get();
        if (snap.exists) {
          _currentUser = AppUser.fromFirestore(snap);
        }
      }
    } catch (e) {
      debugPrint('IdentityDebug: Error updating displayName: $e');
      rethrow;
    }
  }

  /// Ensures that a `users/{uid}` document exists in Firestore on login with `lookupTokens`,
  /// and atomically claims any pending group memberships in a WriteBatch.
  Future<void> ensureUserExists(User firebaseUser) async {
    try {
      final docRef = _firestore.collection('users').doc(firebaseUser.uid);
      final docSnap = await docRef.get();

      final tokens = <String>[];
      final eToken = IdentityHelper.emailToken(firebaseUser.email);
      final pToken = IdentityHelper.phoneToken(firebaseUser.phoneNumber);
      if (eToken != null) tokens.add(eToken);
      if (pToken != null) tokens.add(pToken);

      if (!docSnap.exists) {
        final newAppUser = AppUser(
          uid: firebaseUser.uid,
          displayName: firebaseUser.displayName ?? 'User',
          email: firebaseUser.email,
          phone: firebaseUser.phoneNumber,
          photoUrl: firebaseUser.photoURL,
          lookupTokens: tokens,
          plan: SubscriptionPlan.free,
          subscriptionStatus: 'none',
          dailyTxCount: 0,
          lastTxResetDate: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await docRef.set(newAppUser.toFirestore());
        _currentUser = newAppUser;
        debugPrint('AdDebug: Created default free user profile for ${firebaseUser.uid}');
      } else {
        await docRef.update({
          'lt': tokens,
          if (firebaseUser.email != null) 'e': firebaseUser.email,
          if (firebaseUser.phoneNumber != null) 'p': firebaseUser.phoneNumber,
          'ua': FieldValue.serverTimestamp(),
        });
        final updatedSnap = await docRef.get();
        _currentUser = AppUser.fromFirestore(updatedSnap);
        debugPrint('AdDebug: Loaded user profile for ${firebaseUser.uid}. Plan=${_currentUser?.effectivePlan.name}');
      }

      await _claimPendingMemberships(firebaseUser, tokens);
    } catch (e) {
      debugPrint('AdDebug: UserService ensureUserExists error: $e');
    }
  }

  /// Auto-discovers and claims pending memberships atomically across groups & expenses using WriteBatch.
  Future<void> _claimPendingMemberships(User firebaseUser, List<String> userTokens) async {
    if (userTokens.isEmpty) return;

    try {
      final groupsQuery = await _firestore
          .collection('groups')
          .where('pt', arrayContainsAny: userTokens)
          .get();

      final batch = _firestore.batch();
      bool hasChanges = false;

      for (final doc in groupsQuery.docs) {
        final group = Group.fromMap(doc.data(), doc.id);
        final updatedMemberIds = List<String>.from(group.memberIds);
        final updatedPendingTokens = List<String>.from(group.pendingTokens);
        final updatedMembers = Map<String, GroupMember>.from(group.members);

        String? claimedPendingId;

        group.members.forEach((memberId, member) {
          if (!member.isClaimed && member.inviteToken != null && userTokens.contains(member.inviteToken)) {
            claimedPendingId = memberId;
          }
        });

        if (claimedPendingId != null) {
          hasChanges = true;

          // 1. Update group.memberIds
          updatedMemberIds.remove(claimedPendingId);
          if (!updatedMemberIds.contains(firebaseUser.uid)) {
            updatedMemberIds.add(firebaseUser.uid);
          }

          // 2. Remove claimed token from pendingTokens
          final claimedMember = updatedMembers[claimedPendingId!];
          if (claimedMember?.inviteToken != null) {
            updatedPendingTokens.remove(claimedMember!.inviteToken);
          }

          // 3. Swap member in members map (preserve custom displayName & store linkedAccountName)
          final customName = (claimedMember != null && claimedMember.displayName.isNotEmpty)
              ? claimedMember.displayName
              : (firebaseUser.displayName ?? 'User');

          updatedMembers.remove(claimedPendingId);
          updatedMembers[firebaseUser.uid] = GroupMember(
            displayName: customName,
            isClaimed: true,
            photoUrl: firebaseUser.photoURL,
            linkedAccountName: firebaseUser.displayName,
          );

          // Batch update group document with compact keys (mi, pt, m)
          batch.update(_firestore.collection('groups').doc(group.id), {
            'mi': updatedMemberIds,
            'pt': updatedPendingTokens,
            'm': updatedMembers.map((key, val) => MapEntry(key, val.toMap())),
          });

          // 4. Batch update expenses for this group (compact key 'g', 'p', 's')
          final expensesQuery = await _firestore
              .collection('expenses')
              .where('g', isEqualTo: group.id)
              .get();

          for (final expDoc in expensesQuery.docs) {
            final expData = expDoc.data();
            final String paidById = expData['p'] ?? '';
            final Map<String, dynamic> rawSplits = Map<String, dynamic>.from(expData['s'] ?? {});

            bool expNeedsUpdate = false;
            String newPaidById = paidById;
            final Map<String, dynamic> newSplits = {};

            if (paidById == claimedPendingId) {
              newPaidById = firebaseUser.uid;
              expNeedsUpdate = true;
            }

            rawSplits.forEach((mId, share) {
              if (mId == claimedPendingId) {
                newSplits[firebaseUser.uid] = share;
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

          await ActivityService().logActivity(
            title: 'Member Joined',
            description: '${firebaseUser.displayName ?? "User"} joined group "${group.name}"',
            type: ActivityType.groupUpdate,
            groupId: group.id,
            actorId: firebaseUser.uid,
          );
        }
      }

      if (hasChanges) {
        await batch.commit();
        debugPrint('IdentityDebug: Successfully committed WriteBatch claiming pending memberships for ${firebaseUser.uid}');
      }
    } catch (e) {
      debugPrint('IdentityDebug: Error claiming pending memberships: $e');
    }
  }

  /// Streams real-time `AppUser` document snapshots and caches the current user in memory.
  Stream<AppUser?> watchCurrentUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return null;
      }
      final user = AppUser.fromFirestore(snapshot);
      _currentUser = user;
      debugPrint('AdDebug: User snapshot updated. Plan=${user.effectivePlan.name}, showUiAds=${user.showUiAds}, showRewardedAds=${user.showRewardedAds}');
      return user;
    });
  }

  /// Updates daily transaction usage metrics in Firestore.
  Future<void> updateDailyTxCount(String uid, int count, String resetDate) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'dc': count,
        'lr': resetDate,
        'ua': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('AdDebug: UserService updateDailyTxCount error: $e');
    }
  }

  /// Testing helper method to switch user subscription plan in Firestore.
  Future<void> updateSubscription({
    required String uid,
    required SubscriptionPlan plan,
    String status = 'active',
    DateTime? expiresAt,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'pl': plan.name,
        'ss': status,
        'se': expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
        'ua': FieldValue.serverTimestamp(),
      });
      debugPrint('AdDebug: Updated subscription for $uid to ${plan.name} ($status)');
    } catch (e) {
      debugPrint('AdDebug: UserService updateSubscription error: $e');
    }
  }
}
