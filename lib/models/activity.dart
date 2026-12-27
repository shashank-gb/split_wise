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
    DateTime parsedDate;
    if (data['timestamp'] is Timestamp) {
      parsedDate = (data['timestamp'] as Timestamp).toDate();
    } else if (data['timestamp'] is int) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(data['timestamp']);
    } else {
      parsedDate = DateTime.now();
    }

    final parsedActorName = data['actorName'] ?? data['userName'] ?? 'Someone';
    final parsedGroupName = data['groupName'] ?? data['groupId'] ?? '';

    return ActivityLog(
      id: id,
      groupId: data['groupId'] ?? parsedGroupName,
      actorId: data['actorId'] ?? 'actor',
      actorName: parsedActorName,
      groupName: parsedGroupName,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      type: _stringToType(data['type'] ?? 'other'),
      timestamp: parsedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'actorId': actorId,
      'actorName': actorName,
      'groupName': groupName,
      'title': title,
      'description': description,
      'type': _typeToString(type),
      'timestamp': FieldValue.serverTimestamp(),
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
