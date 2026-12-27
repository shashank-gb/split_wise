import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/compute/balance_calculator.dart';
import 'package:split_wise/models/edge.dart';
import 'package:split_wise/models/expense.dart';

void main() {
  group('Additional BalanceCalculator Tests', () {
    test('Non-equal split (payer covers all)', () {
      final now = DateTime.now();
      final expenses = [
        Expense(
          id: '1',
          groupId: 'g1',
          description: 'Concert',
          amount: 200,
          date: now,
          createdById: 'Alice',
          createdAt: now,
          paidById: 'Alice',
          splits: const {'Bob': 100, 'Charlie': 100},
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // Alice is owed 200 (negative balance in calculator convention)
      expect(balances['Alice'], closeTo(-200.00, 0.01));
      // Bob and Charlie owe 100 each (positive balance)
      expect(balances['Bob'], closeTo(100.00, 0.01));
      expect(balances['Charlie'], closeTo(100.00, 0.01));
    });

    test('Multiple expenses with some non-equal splits', () {
      final now = DateTime.now();
      final expenses = [
        Expense(
          id: '1',
          groupId: 'g1',
          description: 'Groceries',
          amount: 150,
          date: now,
          createdById: 'Alice',
          createdAt: now,
          paidById: 'Alice',
          splits: const {'Bob': 75, 'Charlie': 75},
        ),
        Expense(
          id: '2',
          groupId: 'g1',
          description: 'Movie',
          amount: 60,
          date: now,
          createdById: 'Bob',
          createdAt: now,
          paidById: 'Bob',
          splits: const {'Alice': 30, 'Charlie': 30},
        ),
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // Alice: paid 150, owes 30 for movie -> net creditor (-120)
      expect(balances['Alice'], closeTo(-120.00, 0.01));

      // Bob: paid 60, owes 75 for groceries -> net debtor (+15)
      expect(balances['Bob'], closeTo(15.00, 0.01));

      // Charlie: owes 75 for groceries + 30 for movie -> net debtor (+105)
      expect(balances['Charlie'], closeTo(105.00, 0.01));
    });

    test('Single participant expense', () {
      final now = DateTime.now();
      final expenses = [
        Expense(
          id: '1',
          groupId: 'g1',
          description: 'Coffee',
          amount: 10,
          date: now,
          createdById: 'Alice',
          createdAt: now,
          paidById: 'Alice',
          splits: const {'Alice': 10},
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // Alice pays 10 and consumes 10 -> net balance 0
      expect(balances['Alice'], closeTo(0.00, 0.01));
    });

    test('Zero amount expense', () {
      final now = DateTime.now();
      final expenses = [
        Expense(
          id: '1',
          groupId: 'g1',
          description: 'Free item',
          amount: 0,
          date: now,
          createdById: 'Alice',
          createdAt: now,
          paidById: 'Alice',
          splits: const {'Bob': 0, 'Charlie': 0},
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      expect(balances['Alice'], closeTo(0.00, 0.01));
      expect(balances['Bob'], closeTo(0.00, 0.01));
      expect(balances['Charlie'], closeTo(0.00, 0.01));
    });

    test('Large group equal split', () {
      final now = DateTime.now();
      final share = 5000 / 6;
      final expenses = [
        Expense(
          id: '1',
          groupId: 'g1',
          description: 'Vacation',
          amount: 5000,
          date: now,
          createdById: 'Alice',
          createdAt: now,
          paidById: 'Alice',
          splits: {
            'Alice': share,
            'Bob': share,
            'Charlie': share,
            'Dave': share,
            'Eve': share,
            'Frank': share,
          },
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      expect(balances['Alice'], closeTo(-(5000 - share), 0.01));
      expect(balances['Bob'], closeTo(share, 0.01));
      expect(balances['Charlie'], closeTo(share, 0.01));
      expect(balances['Dave'], closeTo(share, 0.01));
      expect(balances['Eve'], closeTo(share, 0.01));
      expect(balances['Frank'], closeTo(share, 0.01));
    });

    test('June month multi-expense settlement test', () {
      final now = DateTime.now();
      final expenses = [
        Expense(
          id: '1',
          groupId: 'g1',
          description: 'Vacation 1',
          amount: 1457,
          date: now,
          createdById: 'GB',
          createdAt: now,
          paidById: 'GB',
          splits: const {'GB': 364.25, 'TH': 364.25, 'KG': 364.25, 'Nik': 364.25},
        ),
        Expense(
          id: '2',
          groupId: 'g1',
          description: 'Vacation 2',
          amount: 347,
          date: now,
          createdById: 'TH',
          createdAt: now,
          paidById: 'TH',
          splits: const {'GB': 86.75, 'TH': 86.75, 'KG': 86.75, 'Nik': 86.75},
        ),
        Expense(
          id: '3',
          groupId: 'g1',
          description: 'Vacation 3',
          amount: 856,
          date: now,
          createdById: 'KG',
          createdAt: now,
          paidById: 'KG',
          splits: const {'GB': 214.0, 'TH': 214.0, 'KG': 214.0, 'Nik': 214.0},
        ),
        Expense(
          id: '4',
          groupId: 'g1',
          description: 'Vacation 4',
          amount: 1002,
          date: now,
          createdById: 'Nik',
          createdAt: now,
          paidById: 'Nik',
          splits: const {'GB': 250.5, 'TH': 250.5, 'KG': 250.5, 'Nik': 250.5},
        ),
        Expense(
          id: '5',
          groupId: 'g1',
          description: 'Vacation 5',
          amount: 663,
          date: now,
          createdById: 'GB',
          createdAt: now,
          paidById: 'GB',
          splits: const {'GB': 331.5, 'KG': 331.5},
        ),
        Expense(
          id: '6',
          groupId: 'g1',
          description: 'Vacation 6',
          amount: 583,
          date: now,
          createdById: 'GB',
          createdAt: now,
          paidById: 'GB',
          splits: const {'GB': 291.5, 'Nik': 291.5},
        ),
        Expense(
          id: '7',
          groupId: 'g1',
          description: 'Vacation 7',
          amount: 2912,
          date: now,
          createdById: 'GB',
          createdAt: now,
          paidById: 'GB',
          splits: const {'GB': 1456.0, 'TH': 1456.0},
        ),
        Expense(
          id: '8',
          groupId: 'g1',
          description: 'Vacation 8',
          amount: 357,
          date: now,
          createdById: 'TH',
          createdAt: now,
          paidById: 'TH',
          splits: const {'TH': 178.5, 'KG': 178.5},
        ),
        Expense(
          id: '9',
          groupId: 'g1',
          description: 'Vacation 9',
          amount: 112,
          date: now,
          createdById: 'TH',
          createdAt: now,
          paidById: 'TH',
          splits: const {'TH': 56.0, 'Nik': 56.0},
        ),
        Expense(
          id: '10',
          groupId: 'g1',
          description: 'Vacation 10',
          amount: 39,
          date: now,
          createdById: 'Nik',
          createdAt: now,
          paidById: 'Nik',
          splits: const {'Nik': 19.5, 'KG': 19.5},
        ),
        Expense(
          id: '11',
          groupId: 'g1',
          description: 'Vacation 11',
          amount: 310,
          date: now,
          createdById: 'KG',
          createdAt: now,
          paidById: 'KG',
          splits: const {'KG': 155.0, 'GB': 155.0},
        ),
        Expense(
          id: '12',
          groupId: 'g1',
          description: 'Vacation 12',
          amount: 2297,
          date: now,
          createdById: 'KG',
          createdAt: now,
          paidById: 'KG',
          splits: const {'KG': 1148.5, 'Nik': 1148.5},
        ),
        Expense(
          id: '13',
          groupId: 'g1',
          description: 'Vacation 13',
          amount: 1030,
          date: now,
          createdById: 'KG',
          createdAt: now,
          paidById: 'KG',
          splits: const {'KG': 515.0, 'TH': 515.0},
        ),
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      expect(balances['GB'], closeTo(-2465.5, 1));
      expect(balances['KG'], closeTo(-1229.5, 1));
      expect(balances['Nik'], closeTo(1390.0, 1));
      expect(balances['TH'], closeTo(2305.0, 1));

      final List<Edge> settlements = BalanceCalculator.calculateSettlements(balances);
      expect(settlements.length, equals(3));
    });

    test('Immutable Member ID split and settlement test', () {
      final now = DateTime.now();
      final expenses = [
        Expense(
          id: 'exp1',
          groupId: 'g1',
          description: 'Dinner',
          amount: 300,
          date: now,
          createdById: 'uid_alice',
          createdAt: now,
          paidById: 'uid_alice',
          splits: const {
            'uid_alice': 100,
            'uid_bob': 100,
            'pending_charlie_123': 100,
          },
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      expect(balances['uid_alice'], closeTo(-200.00, 0.01));
      expect(balances['uid_bob'], closeTo(100.00, 0.01));
      expect(balances['pending_charlie_123'], closeTo(100.00, 0.01));

      final List<Edge> settlements = BalanceCalculator.calculateSettlements(balances);
      expect(settlements.length, equals(2));
    });
  });
}
