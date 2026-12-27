import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/models/expense.dart';

void main() {
  group('Expense Model Tests', () {
    test('Expense toMap and fromMap compact serialization', () {
      final now = DateTime.now();
      final expense = Expense(
        id: 'exp_1',
        groupId: 'group_1',
        description: 'Dinner',
        amount: 150.0,
        date: now,
        createdById: 'user_1',
        createdAt: now,
        paidById: 'user_1',
        splits: const {
          'user_1': 50.0,
          'user_2': 50.0,
          'pending_3': 50.0,
        },
      );

      final map = expense.toMap();
      expect(map['g'], equals('group_1'));
      expect(map['d'], equals('Dinner'));
      expect(map['a'], equals(150.0));
      expect(map['p'], equals('user_1'));
      expect(map['s']['user_2'], equals(50.0));

      final parsed = Expense.fromMap(map, 'exp_1');
      expect(parsed.groupId, equals('group_1'));
      expect(parsed.description, equals('Dinner'));
      expect(parsed.amount, equals(150.0));
      expect(parsed.paidById, equals('user_1'));
      expect(parsed.splits.length, equals(3));
      expect(parsed.participantIds, containsAll(['user_1', 'user_2', 'pending_3']));
    });
  });
}
