import 'package:flutter/material.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/theme/custom_widgets.dart';

import '../../models/edge.dart';
import 'balance_card.dart';

class BalancesPage extends StatefulWidget {
  final List<Edge> settlements;
  final Map<String, GroupMember>? membersMap;

  const BalancesPage({
    super.key,
    required this.settlements,
    this.membersMap,
  });

  @override
  State<BalancesPage> createState() => _BalancesPageState();
}

class _BalancesPageState extends State<BalancesPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Balances'),
      ),
      body: widget.settlements.isEmpty
          ? const EmptyStateWidget(
              icon: Icons.check_circle_outline_rounded,
              title: 'All Settled Up!',
              description: 'There are no pending debts or settlements required in this group.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.settlements.length + 1,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const SummaryCard(
                    title: 'Calculated Settlements',
                    subtitle: 'Simplified debt transactions to settle all group members',
                    icon: Icons.swap_horiz_rounded,
                  );
                }
                return BalanceCard(
                  balanceItem: widget.settlements[index - 1],
                  membersMap: widget.membersMap,
                );
              },
            ),
    );
  }
}
