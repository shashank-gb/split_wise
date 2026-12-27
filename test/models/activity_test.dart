import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/models/activity.dart';

void main() {
  group('ActivityLog Model Tests', () {
    test('ActivityLog toMap and fromMap compact key serialization', () {
      final now = DateTime.now();
      final log = ActivityLog(
        id: 'log_1',
        groupId: 'group_100',
        actorId: 'uid_alice',
        actorName: 'Alice',
        groupName: 'Summer Trip',
        type: ActivityType.expenseAdd,
        title: 'Expense Added',
        description: 'Alice added Dinner (₹150.00)',
        timestamp: now,
      );

      final map = log.toMap();
      expect(map['g'], equals('group_100'));
      expect(map['a'], equals('uid_alice'));
      expect(map['an'], equals('Alice'));
      expect(map['gn'], equals('Summer Trip'));
      expect(map['ti'], equals('Expense Added'));
      expect(map['d'], equals('Alice added Dinner (₹150.00)'));
      expect(map['ty'], equals('expenseAdd'));

      final parsed = ActivityLog.fromMap(map, 'log_1');
      expect(parsed.groupId, equals('group_100'));
      expect(parsed.actorId, equals('uid_alice'));
      expect(parsed.actorName, equals('Alice'));
      expect(parsed.groupName, equals('Summer Trip'));
      expect(parsed.title, equals('Expense Added'));
      expect(parsed.userName, equals('Alice'));
    });
  });
}
