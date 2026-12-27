import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:split_wise/models/activity.dart';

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

      await _firestore.collection('activity_logs').add({
        'title': title,
        'description': description,
        'type': type.toString().split('.').last,
        'groupId': currentGroupId,
        'actorId': currentActorId,
        'actorName': currentActorName,
        'userName': currentActorName,
        'groupName': currentGroupName,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error logging activity: $e');
    }
  }

  Stream<List<ActivityLog>> getActivities() {
    return _firestore
        .collection('activity_logs')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ActivityLog.fromMap(doc.data(), doc.id))
            .toList());
  }
}
