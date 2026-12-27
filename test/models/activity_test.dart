import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/models/activity.dart';

void main() {
  group('ActivityLog Model Tests', () {
    test('ActivityLog toMap and fromMap serialization', () {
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
      expect(map['groupId'], equals('group_100'));
      expect(map['actorId'], equals('uid_alice'));
      expect(map['actorName'], equals('Alice'));
      expect(map['groupName'], equals('Summer Trip'));

      final parsed = ActivityLog.fromMap(map, 'log_1');
      expect(parsed.actorName, equals('Alice'));
      expect(parsed.groupName, equals('Summer Trip'));
      expect(parsed.userName, equals('Alice'));
    });
  });
}
