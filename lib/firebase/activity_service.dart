import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:split_wise/models/activity.dart';
import 'package:split_wise/services/app_config_service.dart';

class ActivityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> logActivity({
    required String title,
    required String description,
    required ActivityType type,
    String? groupId,
    String? groupName,
    String? actorId,
    String? actorName,
    String? userName,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      final currentActorId = actorId ?? currentUser?.uid ?? 'actor';
      final currentActorName = actorName ?? userName ?? currentUser?.displayName ?? 'Someone';
      final currentGroupId = groupId ?? '';
      final currentGroupName = (groupName != null && groupName.isNotEmpty) ? groupName : currentGroupId;

      final newLog = ActivityLog(
        id: '',
        groupId: currentGroupId,
        actorId: currentActorId,
        actorName: currentActorName,
        groupName: currentGroupName,
        type: type,
        title: title,
        description: description,
        timestamp: DateTime.now(),
      );

      // Add new log document with compact keys (g, gn, a, an, ty, ti, d, t)
      await _firestore.collection('activity_logs').add(newLog.toMap());

      // Trim oldest logs beyond maxActivityLogsPerGroup to bound Firestore storage
      if (currentGroupId.isNotEmpty) {
        final maxLogs = AppConfigService.instance.currentConfig.maxActivityLogsPerGroup;
        if (maxLogs > 0) {
          final existingLogs = await _firestore
              .collection('activity_logs')
              .where('g', isEqualTo: currentGroupId)
              .orderBy('t', descending: true)
              .get();

          if (existingLogs.docs.length > maxLogs) {
            final batch = _firestore.batch();
            final docsToDelete = existingLogs.docs.sublist(maxLogs);
            for (final doc in docsToDelete) {
              batch.delete(doc.reference);
            }
            await batch.commit();
          }
        }
      }
    } catch (e) {
      debugPrint('Error logging activity: $e');
    }
  }

  /// Streams activity logs strictly for groups joined by the user using compact keys.
  Stream<List<ActivityLog>> getActivitiesForUserGroups(List<String> userGroupIds) {
    if (userGroupIds.isEmpty) {
      return Stream.value([]);
    }

    // NOTE: Firestore `whereIn` accepts at most 30 items per query. If a user ever exceeds 30 joined groups, chunk queries or a `visibleToIds` array-contains field should be used.
    final limitedGroupIds = userGroupIds.take(30).toList();

    return _firestore
        .collection('activity_logs')
        .where('g', whereIn: limitedGroupIds)
        .orderBy('t', descending: true)
        .limit(50)
        .snapshots()
        .asyncMap((snapshot) async {
          if (snapshot.docs.isNotEmpty) {
            return snapshot.docs.map((doc) => ActivityLog.fromMap(doc.data(), doc.id)).toList();
          }

          // Fallback query for older uncompressed documents
          final legacySnap = await _firestore
              .collection('activity_logs')
              .where('groupId', whereIn: limitedGroupIds)
              .get();

          return legacySnap.docs.map((doc) => ActivityLog.fromMap(doc.data(), doc.id)).toList();
        });
  }

  /// Default fallback stream for all activities
  Stream<List<ActivityLog>> getActivities() {
    return _firestore
        .collection('activity_logs')
        .orderBy('t', descending: true)
        .limit(50)
        .snapshots()
        .asyncMap((snapshot) async {
          if (snapshot.docs.isNotEmpty) {
            return snapshot.docs.map((doc) => ActivityLog.fromMap(doc.data(), doc.id)).toList();
          }

          final legacySnap = await _firestore
              .collection('activity_logs')
              .orderBy('timestamp', descending: true)
              .limit(50)
              .get();

          return legacySnap.docs.map((doc) => ActivityLog.fromMap(doc.data(), doc.id)).toList();
        });
  }
}
