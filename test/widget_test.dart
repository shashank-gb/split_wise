import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/theme/custom_widgets.dart';

void main() {
  testWidgets('AvatarCircle renders correct initials', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AvatarCircle(name: 'Shashank GB', radius: 24),
        ),
      ),
    );

    expect(find.text('S'), findsOneWidget);
  });

  testWidgets('CategoryBadge renders label and icon for group type', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CategoryBadge(
            type: GroupType.trip,
          ),
        ),
      ),
    );

    expect(find.text('Trip'), findsOneWidget);
    expect(find.byIcon(Icons.flight_takeoff_rounded), findsOneWidget);
  });
}
