import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/models/expense.dart';

void main() {
  group('Claim Pending Member Expense Re-linking Tests', () {
    test('Expense splits map updates pending_<uuid> to real user.uid', () {
      final now = DateTime.now();
      final expense = Expense(
        id: 'exp1',
        groupId: 'group_100',
        description: 'Dinner',
        amount: 200,
        date: now,
        createdById: 'uid_alice',
        createdAt: now,
        paidById: 'uid_alice',
        splits: const {
          'uid_alice': 100,
          'pending_rahul_123': 100,
        },
      );

      final Map<String, double> updatedSplits = {};
      final String pendingId = 'pending_rahul_123';
      final String realUid = 'uid_rahul';

      expense.splits.forEach((mId, share) {
        if (mId == pendingId) {
          updatedSplits[realUid] = share;
        } else {
          updatedSplits[mId] = share;
        }
      });

      final reLinkedExpense = Expense(
        id: expense.id,
        groupId: expense.groupId,
        description: expense.description,
        amount: expense.amount,
        date: expense.date,
        createdById: expense.createdById,
        createdAt: expense.createdAt,
        paidById: expense.paidById == pendingId ? realUid : expense.paidById,
        splits: updatedSplits,
      );

      expect(reLinkedExpense.splits.containsKey('uid_rahul'), isTrue);
      expect(reLinkedExpense.splits.containsKey('pending_rahul_123'), isFalse);
      expect(reLinkedExpense.splits['uid_rahul'], equals(100.0));
    });
  });
}
