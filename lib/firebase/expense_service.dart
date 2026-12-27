import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:split_wise/firebase/activity_service.dart';
import 'package:split_wise/models/activity.dart';
import 'package:split_wise/models/expense.dart';

class ExpenseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<List<Expense>> getExpensesByGroup(String groupId) {
    return _firestore
        .collection('expenses')
        .where('groupId', isEqualTo: groupId)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Expense.fromMap(doc.data(), doc.id))
        .toList());
  }

  Future<List<Expense>> fetchExpensesOfGroup(String groupId) async {
    final snapshot = await _firestore
        .collection('expenses')
        .where('groupId', isEqualTo: groupId)
        .get();

    return snapshot.docs.map(
            (doc) => Expense.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<void> addExpense({
    required String groupId,
    String? groupName,
    required String description,
    required double amount,
    required DateTime date,
    required String paidById,
    required Map<String, double> splits,
  }) async {
    try {
      final user = _auth.currentUser;
      final createdById = user?.uid ?? paidById;
      final resolvedGroupName = groupName ?? await _getGroupName(groupId);

      await _firestore.collection('expenses').add({
        'groupId': groupId,
        'description': description,
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'createdById': createdById,
        'paidById': paidById,
        'splits': splits,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await ActivityService().logActivity(
        title: 'Expense Added',
        description: 'Added expense "$description" (₹${amount.toStringAsFixed(2)})',
        type: ActivityType.expenseAdd,
        groupId: groupId,
        groupName: resolvedGroupName,
        actorId: createdById,
      );
    } catch (e) {
      throw Exception('Failed to add expense: $e');
    }
  }

  Future<void> updateExpense({
    required String expenseId,
    required String groupId,
    String? groupName,
    required String description,
    required double amount,
    required DateTime date,
    required String paidById,
    required Map<String, double> splits,
  }) async {
    try {
      final user = _auth.currentUser;
      final resolvedGroupName = groupName ?? await _getGroupName(groupId);

      await _firestore.collection('expenses').doc(expenseId).update({
        'groupId': groupId,
        'description': description,
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'paidById': paidById,
        'splits': splits,
      });

      await ActivityService().logActivity(
        title: 'Expense Updated',
        description: 'Updated expense "$description" (₹${amount.toStringAsFixed(2)})',
        type: ActivityType.expenseAdd,
        groupId: groupId,
        groupName: resolvedGroupName,
        actorId: user?.uid ?? paidById,
      );
    } catch (e) {
      throw Exception('Failed to update expense: $e');
    }
  }

  Future<void> deleteExpense(String expenseId, {String? groupName}) async {
    final user = _auth.currentUser;
    final doc = await _firestore.collection('expenses').doc(expenseId).get();
    final data = doc.data();
    final description = data?['description'] ?? 'Expense';
    final groupId = data?['groupId'] ?? '';
    final resolvedGroupName = groupName ?? await _getGroupName(groupId);

    await _firestore.collection('expenses').doc(expenseId).delete();

    await ActivityService().logActivity(
      title: 'Expense Deleted',
      description: 'Deleted expense "$description"',
      type: ActivityType.expenseDelete,
      groupId: groupId,
      groupName: resolvedGroupName,
      actorId: user?.uid ?? 'actor',
    );
  }

  Future<String> _getGroupName(String groupId) async {
    if (groupId.isEmpty) return 'Group';
    try {
      final docSnap = await _firestore.collection('groups').doc(groupId).get();
      return docSnap.data()?['name'] ?? 'Group';
    } catch (_) {
      return 'Group';
    }
  }
}
