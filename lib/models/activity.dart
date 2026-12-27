import 'package:cloud_firestore/cloud_firestore.dart';

enum ActivityType {
  groupCreate,
  groupUpdate,
  groupDelete,
  expenseAdd,
  expenseDelete,
  settleUp,
  other,
}

class ActivityLog {
  final String id;
  final String groupId;
  final String actorId;
  final String actorName;
  final String groupName;
  final ActivityType type;
  final String title;
  final String description;
  final DateTime timestamp;

  ActivityLog({
    required this.id,
    required this.groupId,
    required this.actorId,
    required this.actorName,
    required this.groupName,
    required this.type,
    required this.title,
    required this.description,
    required this.timestamp,
  });

  /// Compatibility getter
  String get userName => actorName;

  factory ActivityLog.fromMap(Map<String, dynamic> data, String id) {
    final tVal = data['t'] ?? data['timestamp'];
    DateTime parsedDate;
    if (tVal is Timestamp) {
      parsedDate = tVal.toDate();
    } else if (tVal is int) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(tVal);
    } else {
      parsedDate = DateTime.now();
    }

    final parsedActorName = data['an'] ?? data['actorName'] ?? data['userName'] ?? 'Someone';
    final parsedGroupName = data['gn'] ?? data['groupName'] ?? data['g'] ?? data['groupId'] ?? '';

    return ActivityLog(
      id: id,
      groupId: data['g'] ?? data['groupId'] ?? parsedGroupName,
      actorId: data['a'] ?? data['actorId'] ?? 'actor',
      actorName: parsedActorName,
      groupName: parsedGroupName,
      title: data['ti'] ?? data['title'] ?? '',
      description: data['d'] ?? data['description'] ?? '',
      type: _stringToType(data['ty'] ?? data['type'] ?? 'other'),
      timestamp: parsedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'g': groupId,
      'gn': groupName,
      'a': actorId,
      'an': actorName,
      'ty': _typeToString(type),
      'ti': title,
      'd': description,
      't': FieldValue.serverTimestamp(),
    };
  }

  static String _typeToString(ActivityType type) {
    return type.toString().split('.').last;
  }

  static ActivityType _stringToType(String typeStr) {
    return ActivityType.values.firstWhere(
      (e) => e.toString().split('.').last == typeStr,
      orElse: () => ActivityType.other,
    );
  }
}
