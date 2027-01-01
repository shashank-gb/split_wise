import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/models/group_member.dart';

void main() {
  group('Group Model Tests', () {
    test('Group toMap and fromMap compact key serialization', () {
      final now = DateTime.now();
      final group = Group(
        id: 'group_1',
        name: 'Summer Trip',
        type: GroupType.trip,
        createdById: 'user_1',
        createdAt: now,
        memberIds: const ['user_1', 'pending_2'],
        pendingTokens: const ['email:friend@example.com'],
        members: {
          'user_1': GroupMember(displayName: 'Alice', isClaimed: true),
          'pending_2': GroupMember(
            displayName: 'Rahul (Office)',
            isClaimed: false,
            inviteToken: 'email:friend@example.com',
            inviteCode: 'X7K9P2',
            linkedAccountName: 'Rahul Sharma',
          ),
        },
        txCount: 15,
      );

      final map = group.toMap();
      expect(map['n'], equals('Summer Trip'));
      expect(map['tc'], equals(15));
      expect(map['mi'], containsAll(['user_1', 'pending_2']));
      expect(map['m']['pending_2']['dn'], equals('Rahul (Office)'));
      expect(map['m']['pending_2']['ln'], equals('Rahul Sharma'));
      expect(map['m']['pending_2']['co'], equals('X7K9P2'));

      final parsedGroup = Group.fromMap(map, 'group_1');
      expect(parsedGroup.name, equals('Summer Trip'));
      expect(parsedGroup.txCount, equals(15));
      expect(parsedGroup.members['pending_2']?.displayName, equals('Rahul (Office)'));
      expect(parsedGroup.members['pending_2']?.linkedAccountName, equals('Rahul Sharma'));
      expect(parsedGroup.members['pending_2']?.inviteCode, equals('X7K9P2'));
    });
  });
}
