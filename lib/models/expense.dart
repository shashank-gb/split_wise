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
    DateTime parsedDate;
    if (data['date'] is int) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch(data['date']);
    } else if (data['date'] is Timestamp) {
      parsedDate = (data['date'] as Timestamp).toDate();
    } else {
      parsedDate = DateTime.now();
    }

    DateTime parsedCreatedAt;
    if (data['createdAt'] is Timestamp) {
      parsedCreatedAt = (data['createdAt'] as Timestamp).toDate();
    } else if (data['createdAt'] is int) {
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(data['createdAt']);
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final Map<String, double> parsedSplits = {};
    if (data['splits'] is Map) {
      final rawMap = data['splits'] as Map<String, dynamic>;
      rawMap.forEach((key, val) {
        parsedSplits[key] = (val as num).toDouble();
      });
    }

    return Expense(
      id: id,
      groupId: data['groupId'] ?? '',
      description: data['description'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      date: parsedDate,
      createdById: data['createdById'] ?? '',
      createdAt: parsedCreatedAt,
      paidById: data['paidById'] ?? '',
      splits: parsedSplits,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'description': description,
      'amount': amount,
      'date': date.millisecondsSinceEpoch,
      'createdById': createdById,
      'createdAt': createdAt,
      'paidById': paidById,
      'splits': splits,
    };
  }
}
