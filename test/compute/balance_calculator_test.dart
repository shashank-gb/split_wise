import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/compute/balance_calculator.dart';
import 'package:split_wise/models/edge.dart';
import 'package:split_wise/models/expense.dart';

void main() {
  group('Additional BalanceCalculator Tests', () {
    test('Non-equal split (payer covers all)', () {
      final expenses = [
        Expense(
          id: '1',
          description: 'Concert',
          amount: 200,
          date: DateTime.now(),
          paidBy: 'Alice',
          splitEqually: false, // Payer covers all
          selectedFriends: ['Bob', 'Charlie'],
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // Alice pays full amount, others owe nothing
      expect(balances['Alice'], closeTo(200.00, 0.01));
      expect(balances['Bob'], closeTo(-100.00, 0.01));
      expect(balances['Charlie'], closeTo(-100.00, 0.01));
    });

    test('Multiple expenses with some non-equal splits', () {
      final expenses = [
        Expense(
          id: '1',
          description: 'Groceries',
          amount: 150,
          date: DateTime.now(),
          paidBy: 'Alice',
          splitEqually: false, // Alice covers all
          selectedFriends: ['Bob', 'Charlie'],
        ),
        Expense(
          id: '2',
          description: 'Movie',
          amount: 60,
          date: DateTime.now(),
          paidBy: 'Bob',
          splitEqually: true,
          selectedFriends: ['Alice', 'Charlie'],
        ),
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // Alice: +150 (groceries) -30 (movie) = +120
      expect(balances['Alice'], closeTo(120.00, 0.01));

      // Bob: -75 (groceries) +60 (movie) = -15
      expect(balances['Bob'], closeTo(-15.00, 0.01));

      // Charlie: -75 (groceries) -30 (movie) = -105
      expect(balances['Charlie'], closeTo(-105.00, 0.01));
    });

    test('Single participant expense', () {
      final expenses = [
        Expense(
          id: '1',
          description: 'Coffee',
          amount: 10,
          date: DateTime.now(),
          paidBy: 'Alice',
          splitEqually: true,
          selectedFriends: [], // Just Alice
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // Alice pays and is the only participant
      expect(balances['Alice'], closeTo(10.00, 0.01));
    });

    test('Zero amount expense', () {
      final expenses = [
        Expense(
          id: '1',
          description: 'Free item',
          amount: 0,
          date: DateTime.now(),
          paidBy: 'Alice',
          splitEqually: true,
          selectedFriends: ['Bob', 'Charlie'],
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // All balances should be zero
      expect(balances['Alice'], closeTo(0.00, 0.01));
      expect(balances['Bob'], closeTo(0.00, 0.01));
      expect(balances['Charlie'], closeTo(0.00, 0.01));
    });

    test('Large group equal split', () {
      final expenses = [
        Expense(
          id: '1',
          description: 'Vacation',
          amount: 5000,
          date: DateTime.now(),
          paidBy: 'Alice',
          splitEqually: true,
          selectedFriends: ['Alice', 'Bob', 'Charlie', 'Dave', 'Eve', 'Frank'],
        )
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      // 6 people total (Alice + 5 friends)
      final share = 5000 / 6;

      expect(balances['Alice'], closeTo(5000 - share, 0.01));
      expect(balances['Bob'], closeTo(-share, 0.01));
      expect(balances['Charlie'], closeTo(-share, 0.01));
      expect(balances['Dave'], closeTo(-share, 0.01));
      expect(balances['Eve'], closeTo(-share, 0.01));
      expect(balances['Frank'], closeTo(-share, 0.01));
    });

    test('June month test', () {
      final expenses = [
        Expense(
          id: '1',
          description: 'Vacation',
          amount: 1457,
          date: DateTime.now(),
          paidBy: 'GB',
          splitEqually: true,
          selectedFriends: ["GB", "TH", "KG", "Nik"],
        ),
        Expense(
          id: '2',
          description: 'Vacation',
          amount: 347,
          date: DateTime.now(),
          paidBy: 'TH',
          splitEqually: true,
          selectedFriends: ["GB", "TH", "KG", "Nik"],
        ),
        Expense(
          id: '3',
          description: 'Vacation',
          amount: 856,
          date: DateTime.now(),
          paidBy: 'KG',
          splitEqually: true,
          selectedFriends: ["GB", "TH", "KG", "Nik"],
        ),
        Expense(
          id: '4',
          description: 'Vacation',
          amount: 1002,
          date: DateTime.now(),
          paidBy: 'Nik',
          splitEqually: true,
          selectedFriends: ["GB", "TH", "KG", "Nik"],
        ),
        Expense(
          id: '5',
          description: 'Vacation',
          amount: 663,
          date: DateTime.now(),
          paidBy: 'GB',
          splitEqually: true,
          selectedFriends: ["KG"],
        ),
        Expense(
          id: '6',
          description: 'Vacation',
          amount: 583,
          date: DateTime.now(),
          paidBy: 'GB',
          splitEqually: true,
          selectedFriends: ["Nik"],
        ),
        Expense(
          id: '7',
          description: 'Vacation',
          amount: 2912,
          date: DateTime.now(),
          paidBy: 'GB',
          splitEqually: true,
          selectedFriends: ["TH"],
        ),
        Expense(
          id: '8',
          description: 'Vacation',
          amount: 357,
          date: DateTime.now(),
          paidBy: 'TH',
          splitEqually: true,
          selectedFriends: ["KG"],
        ),
        Expense(
          id: '9',
          description: 'Vacation',
          amount: 112,
          date: DateTime.now(),
          paidBy: 'TH',
          splitEqually: true,
          selectedFriends: ["Nik"],
        ),
        Expense(
          id: '10',
          description: 'Vacation',
          amount: 39,
          date: DateTime.now(),
          paidBy: 'Nik',
          splitEqually: true,
          selectedFriends: ["KG"],
        ),
        Expense(
          id: '11',
          description: 'Vacation',
          amount: 310,
          date: DateTime.now(),
          paidBy: 'KG',
          splitEqually: true,
          selectedFriends: ["GB"],
        ),
        Expense(
          id: '2',
          description: 'Vacation',
          amount: 2297,
          date: DateTime.now(),
          paidBy: 'KG',
          splitEqually: true,
          selectedFriends: ["Nik"],
        ),
        Expense(
          id: '2',
          description: 'Vacation',
          amount: 1030,
          date: DateTime.now(),
          paidBy: 'KG',
          splitEqually: true,
          selectedFriends: ["TH"],
        ),
      ];

      final balances = BalanceCalculator.calculateNetBalances(expenses);

      expect(balances['Nik'], closeTo(2866, 1));
      expect(balances['TH'], closeTo(4041.5, 1));
      expect(balances['GB'], closeTo(-4389, 1));
      expect(balances['KG'], closeTo(-2518, 1));

      final settlements = BalanceCalculator.calculateSettlements(balances);

      settlements.sort((a, b) => a.amount.compareTo(b.amount));

      expect(settlements[0], equals(Edge(from: "Nik", to: "GB", amount: 348.0)));
      expect(settlements[1], equals(Edge(from: "Nik", to: "KG", amount: 2518.5)));
      expect(settlements[2], equals(Edge(from: "TH", to: "GB", amount: 4041.5)));
    });
  });
}