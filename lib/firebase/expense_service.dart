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
        .where('g', isEqualTo: groupId)
        .snapshots()
        .asyncMap((snapshot) async {
          if (snapshot.docs.isNotEmpty) {
            return snapshot.docs.map((doc) => Expense.fromMap(doc.data(), doc.id)).toList();
          }

          // Fallback query for older uncompressed documents
          final legacySnap = await _firestore
              .collection('expenses')
              .where('groupId', isEqualTo: groupId)
              .get();

          return legacySnap.docs.map((doc) => Expense.fromMap(doc.data(), doc.id)).toList();
        });
  }

  Future<List<Expense>> fetchExpensesOfGroup(String groupId) async {
    final snapshot = await _firestore
        .collection('expenses')
        .where('g', isEqualTo: groupId)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs.map((doc) => Expense.fromMap(doc.data(), doc.id)).toList();
    }

    // Fallback query for older uncompressed documents
    final legacySnap = await _firestore
        .collection('expenses')
        .where('groupId', isEqualTo: groupId)
        .get();

    return legacySnap.docs.map((doc) => Expense.fromMap(doc.data(), doc.id)).toList();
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

      final newExpense = Expense(
        id: '',
        groupId: groupId,
        description: description,
        amount: amount,
        date: date,
        createdById: createdById,
        createdAt: DateTime.now(),
        paidById: paidById,
        splits: splits,
      );

      final batch = _firestore.batch();
      final expDocRef = _firestore.collection('expenses').doc();

      final expMap = newExpense.toMap();
      expMap['c'] = FieldValue.serverTimestamp();
      batch.set(expDocRef, expMap);

      // Atomically increment txCount on group doc
      batch.update(_firestore.collection('groups').doc(groupId), {
        'txCount': FieldValue.increment(1),
      });

      await batch.commit();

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

      final updatedExpense = Expense(
        id: expenseId,
        groupId: groupId,
        description: description,
        amount: amount,
        date: date,
        createdById: user?.uid ?? paidById,
        createdAt: date,
        paidById: paidById,
        splits: splits,
      );

      final expMap = updatedExpense.toMap();
      expMap.remove('c'); // Do not overwrite creation timestamp

      await _firestore.collection('expenses').doc(expenseId).update(expMap);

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
    if (!doc.exists) return;

    final expense = Expense.fromMap(doc.data()!, doc.id);
    final description = expense.description;
    final groupId = expense.groupId;
    final resolvedGroupName = groupName ?? await _getGroupName(groupId);

    final batch = _firestore.batch();
    batch.delete(doc.reference);

    if (groupId.isNotEmpty) {
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      final currentTxCount = (groupDoc.data()?['txCount'] as num?)?.toInt() ?? 0;
      if (currentTxCount > 0) {
        batch.update(_firestore.collection('groups').doc(groupId), {
          'txCount': FieldValue.increment(-1),
        });
      }
    }

    await batch.commit();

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
