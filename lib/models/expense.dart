import 'package:cloud_firestore/cloud_firestore.dart';

class Expense {
  final String id;
  final String groupId;
  final String description;
  final double amount;
  final DateTime date;
  final String createdById;
  final DateTime createdAt;
  final String paidById; // References group.members key (UID or pending_<uuid>)
  final Map<String, double> splits; // Maps participant memberId -> owed amount

  Expense({
    required this.id,
    required this.groupId,
    required this.description,
    required this.amount,
    required this.date,
    required this.createdById,
    required this.createdAt,
    required this.paidById,
    required this.splits,
  });

  /// Compatibility getters
  List<String> get participantIds => splits.keys.toList();
  List<String> get selectedFriends => splits.keys.toList();
  String get paidBy => paidById;
  String? get groupName => null;
  bool get splitEqually => true;

  factory Expense.fromMap(Map<String, dynamic> data, String id) {
    final dateVal = data['t'] ?? data['date'];
    DateTime parsedDate;
    if (dateVal is int) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(dateVal);
    } else if (dateVal is Timestamp) {
      parsedDate = dateVal.toDate();
    } else {
      parsedDate = DateTime.now();
    }

    final createdVal = data['c'] ?? data['createdAt'];
    DateTime parsedCreatedAt;
    if (createdVal is Timestamp) {
      parsedCreatedAt = createdVal.toDate();
    } else if (createdVal is int) {
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(createdVal);
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final rawSplitsData = data['s'] ?? data['splits'];
    final Map<String, double> parsedSplits = {};
    if (rawSplitsData is Map) {
      final rawMap = rawSplitsData as Map<String, dynamic>;
      rawMap.forEach((key, val) {
        parsedSplits[key] = (val as num).toDouble();
      });
    }

    return Expense(
      id: id,
      groupId: data['g'] ?? data['groupId'] ?? '',
      description: data['d'] ?? data['description'] ?? '',
      amount: (data['a'] ?? data['amount'] ?? 0).toDouble(),
      date: parsedDate,
      createdById: data['cb'] ?? data['createdById'] ?? '',
      createdAt: parsedCreatedAt,
      paidById: data['p'] ?? data['paidById'] ?? '',
      splits: parsedSplits,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'g': groupId,
      'd': description,
      'a': amount,
      't': date.millisecondsSinceEpoch,
      'cb': createdById,
      'c': createdAt,
      'p': paidById,
      's': splits,
    };
  }
}
