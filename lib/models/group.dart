import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:split_wise/models/group_member.dart';

enum GroupType { trip, home, couple, other }

class Group {
  final String id;
  final String name;
  final GroupType type;
  final String createdById; // Creator's Firebase UID
  final DateTime createdAt;
  final List<String> memberIds; // Real UIDs + pending_<uuid>s
  final List<String> pendingTokens; // Lookup tokens ONLY for unclaimed members
  final Map<String, GroupMember> members; // Keyed by memberId
  final int txCount; // Count of total expenses in group

  Group({
    required this.id,
    required this.name,
    required this.type,
    required this.createdById,
    required this.createdAt,
    required this.memberIds,
    required this.pendingTokens,
    required this.members,
    this.txCount = 0,
  });

  /// Helper list getter for UI iteration
  List<GroupMember> get membersList => members.values.toList();

  /// Alias for pendingTokens
  List<String> get pendingIdentifiers => pendingTokens;

  factory Group.fromMap(Map<String, dynamic> data, String id) {
    DateTime parsedCreatedAt;
    if (data['createdAt'] is Timestamp) {
      parsedCreatedAt = (data['createdAt'] as Timestamp).toDate();
    } else if (data['createdAt'] is int) {
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(data['createdAt']);
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final Map<String, GroupMember> parsedMembers = {};
    if (data['members'] is Map) {
      final rawMap = data['members'] as Map<String, dynamic>;
      rawMap.forEach((key, val) {
        if (val is Map<String, dynamic>) {
          parsedMembers[key] = GroupMember.fromMap(val);
        }
      });
    }

    return Group(
      id: id,
      name: data['name'] ?? '',
      type: _stringToGroupType(data['type'] ?? 'other'),
      createdById: data['createdById'] ?? '',
      createdAt: parsedCreatedAt,
      memberIds: List<String>.from(data['memberIds'] ?? []),
      pendingTokens: List<String>.from(data['pendingTokens'] ?? data['pendingIdentifiers'] ?? []),
      members: parsedMembers,
      txCount: (data['txCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': _groupTypeToString(type),
      'createdById': createdById,
      'createdAt': createdAt,
      'memberIds': memberIds,
      'pendingTokens': pendingTokens,
      'members': members.map((key, val) => MapEntry(key, val.toMap())),
      'txCount': txCount,
    };
  }

  static String _groupTypeToString(GroupType type) {
    return type.toString().split('.').last;
  }

  static GroupType _stringToGroupType(String type) {
    return GroupType.values.firstWhere(
      (e) => e.toString().split('.').last == type,
      orElse: () => GroupType.other,
    );
  }
}
