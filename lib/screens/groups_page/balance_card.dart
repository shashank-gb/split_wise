import 'package:flutter/material.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';

import '../../models/edge.dart';

class BalanceCard extends StatefulWidget {
  final Edge balanceItem;
  final Map<String, GroupMember>? membersMap;
  final VoidCallback? onSettleTap;

  const BalanceCard({
    super.key,
    required this.balanceItem,
    this.membersMap,
    this.onSettleTap,
  });

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard> {
  String _resolveName(String idOrName) {
    if (widget.membersMap != null && widget.membersMap!.containsKey(idOrName)) {
      return widget.membersMap![idOrName]!.displayName;
    }
    return idOrName;
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.balanceItem;
    final fromName = _resolveName(item.from);
    final toName = _resolveName(item.to);

    if (item.isSettled) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              AvatarCircle(name: fromName, radius: 20),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fromName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'All settled up',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.positive,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.check_circle_rounded, color: AppColors.positive, size: 24),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                // Debtor Avatar
                Column(
                  children: [
                    AvatarCircle(name: fromName, radius: 22),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 60,
                      child: Text(
                        fromName,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),

                // Directional Arrow & Status
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.arrow_forward_rounded, color: AppColors.textMuted, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            'owes',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.negative.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_rounded, color: AppColors.textMuted, size: 20),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹${item.amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.negative,
                        ),
                      ),
                    ],
                  ),
                ),

                // Creditor Avatar
                Column(
                  children: [
                    AvatarCircle(name: toName, radius: 22),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 60,
                      child: Text(
                        toName,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
