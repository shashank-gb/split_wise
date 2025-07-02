import 'dart:math';

import 'package:collection/collection.dart';
import 'package:split_wise/models/edge.dart';
import 'package:split_wise/models/expense.dart';

class BalanceCalculator {

  static Map<String, double> calculateNetBalances(List<Expense> expenses) {
    Map<String, double> balances = <String, double>{};

    for (final expense in expenses) {
      double share = expense.amount / expense.selectedFriends.length;
      String payer = expense.paidBy;

      balances[payer] = (balances[payer] ?? 0) + expense.amount;
      
      for (var person in expense.selectedFriends) {
        balances[person] = (balances[person] ?? 0) - share;
      }
    }
    balances = balances.map((k, v) => MapEntry(k, -v));
    return balances;
  }

  static List<Edge> calculateSettlements(Map<String, double> balances) {

    List<Edge> settlements = [];

    final creditors = PriorityQueue<MapEntry<String, double>>((a, b) => a.value.compareTo(b.value));
    final debtors = PriorityQueue<MapEntry<String, double>>((a, b) => b.value.compareTo(a.value));

    for (MapEntry<String, double> entry in balances.entries) {
      double balance = entry.value;
      if (balance.abs() < 1e-6) continue;
      if (balance > 0) {
        debtors.add(MapEntry(entry.key, entry.value));
      } else {
        creditors.add(MapEntry(entry.key, entry.value));
      }
    }

    while (debtors.isNotEmpty && creditors.isNotEmpty) {

      MapEntry<String, double> debtor = debtors.removeFirst();
      MapEntry<String, double> creditor = creditors.removeFirst();

      double debit = debtor.value;
      double credit = -creditor.value;

      double settledAmt = min(debit, credit);
      
      settlements.add(Edge(from: debtor.key, to: creditor.key, amount: settledAmt));

      double newDebtorBal = debit - settledAmt;
      double newCreditorBal = credit - settledAmt;

      if (newDebtorBal > 1e-6) {
        debtors.add(MapEntry(debtor.key, newDebtorBal));
      }

      if (newCreditorBal > 1e-6) {
        creditors.add(MapEntry(creditor.key, -newCreditorBal));
      }

    }

    return settlements;

  }

}