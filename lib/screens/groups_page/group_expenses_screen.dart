import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:split_wise/compute/balance_calculator.dart';
import 'package:split_wise/firebase/expense_service.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/models/expense.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/screens/groups_page/add_expense_screen.dart';
import 'package:split_wise/screens/groups_page/add_friends_to_group.dart';
import 'package:split_wise/screens/groups_page/balances_page.dart';
import 'package:split_wise/screens/groups_page/group_settings_page.dart';
import 'package:split_wise/services/ad_manager.dart';
import 'package:split_wise/services/ad_unit_ids.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/services/pdf_exporter.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';
import 'package:split_wise/theme/native_ad_card.dart';

import '../../models/edge.dart';

class GroupExpensesScreen extends StatefulWidget {
  final Group group;

  const GroupExpensesScreen({super.key, required this.group});

  @override
  State<GroupExpensesScreen> createState() => _GroupExpensesScreenState();
}

class _GroupExpensesScreenState extends State<GroupExpensesScreen> {
  @override
  Widget build(BuildContext context) {
    final expenseService = Provider.of<ExpenseService>(context, listen: false);
    final groupService = Provider.of<GroupService>(context, listen: false);

    return StreamBuilder<Group?>(
      stream: groupService.getGroupStream(widget.group.id),
      builder: (context, groupSnapshot) {
        final liveGroup = groupSnapshot.data ?? widget.group;

        return Scaffold(
          appBar: AppBar(
            title: Text(liveGroup.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GroupSettingsPage(group: liveGroup),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Action Pill Buttons Bar
              _buildActionButtons(liveGroup, expenseService),
              const SizedBox(height: 8),

              // Members & Expense Content
              Expanded(
                child: liveGroup.members.isEmpty
                    ? _buildAddMembersCard(context, liveGroup.id)
                    : _buildExpensesList(liveGroup, expenseService),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'group_expenses_screen_fab',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddExpenseScreen(
                    groupId: liveGroup.id,
                    groupName: liveGroup.name,
                    groupTxCount: liveGroup.txCount,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Expense'),
          ),
        );
      },
    );
  }

  Future<List<Edge>> getSettlements(ExpenseService expenseService, String groupId) async {
    final expenses = await expenseService.fetchExpensesOfGroup(groupId);
    return BalanceCalculator.calculateSettlements(
      BalanceCalculator.calculateNetBalances(expenses),
    );
  }

  Widget _buildActionButtons(Group liveGroup, ExpenseService expenseService) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              label: "Balances",
              icon: Icons.account_balance_rounded,
              color: AppColors.primary,
              textColor: Colors.white,
              iconColor: Colors.white,
              onTap: () async {
                AdManager.instance.showRewardedInterstitial(
                  onRewardEarned: (_) {},
                );
                List<Edge> settlements = await getSettlements(expenseService, liveGroup.id);
                if (mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BalancesPage(
                        settlements: settlements,
                        membersMap: liveGroup.members,
                      ),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildActionButton(
              label: "Export PDF",
              icon: Icons.picture_as_pdf_rounded,
              color: AppColors.surfaceSubtle,
              textColor: AppColors.textPrimary,
              iconColor: AppColors.primary,
              onTap: () {
                AdManager.instance.showRewardedAd(
                  onRewardEarned: (_) {},
                  onDismissed: () async {
                    final expenses = await expenseService.fetchExpensesOfGroup(liveGroup.id);
                    final settlements = await getSettlements(expenseService, liveGroup.id);
                    if (mounted) {
                      await PdfExporter.exportGroupPdf(
                        context: context,
                        group: liveGroup,
                        expenses: expenses,
                        settlements: settlements,
                      );
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    Color textColor = Colors.white,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color == AppColors.surfaceSubtle ? AppColors.border : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: iconColor ?? textColor),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddMembersCard(BuildContext context, String groupId) {
    return EmptyStateWidget(
      icon: Icons.person_add_alt_1_rounded,
      title: "You're the only one here",
      description: "Invite friends to start sharing and splitting expenses together.",
      buttonLabel: "Add Members",
      onButtonPressed: () => _navigateToAddMembers(groupId),
    );
  }

  void _navigateToAddMembers(String groupId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFriendsToGroupScreen(groupId: groupId),
      ),
    );
  }

  Widget _buildExpensesList(Group liveGroup, ExpenseService expenseService) {
    return StreamBuilder<List<Expense>>(
      stream: expenseService.getExpensesByGroup(liveGroup.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Error loading expenses'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final expenses = snapshot.data ?? [];

        if (expenses.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: 'No Expenses Yet',
            description: 'Tap the "Add Expense" button below to add your first group bill.',
          );
        }

        final interval = AdUnitIds.useTestAds
            ? 2
            : AppConfigService.instance.currentConfig.nativeAdInterval;

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: expenses.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final expense = expenses[index];
            final itemTile = _buildExpenseItem(liveGroup, expense, expenseService);
            if ((index + 1) % interval == 0) {
              return Column(
                children: [
                  itemTile,
                  const NativeAdCard(),
                ],
              );
            }
            return itemTile;
          },
        );
      },
    );
  }

  Widget _buildExpenseItem(Group liveGroup, Expense expense, ExpenseService expenseService) {
    final payerName = liveGroup.members[expense.paidById]?.displayName ?? expense.paidById;

    return Dismissible(
      key: Key(expense.id),
      direction: DismissDirection.horizontal,
      background: Container(
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Row(
          children: [
            Icon(Icons.edit_rounded, color: Colors.white, size: 26),
            SizedBox(width: 8),
            Text(
              'Edit',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        decoration: BoxDecoration(
          color: AppColors.negative.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
            SizedBox(width: 8),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddExpenseScreen(
                groupId: liveGroup.id,
                groupName: liveGroup.name,
                expense: expense,
              ),
            ),
          );
          return false;
        } else {
          return await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Delete Expense'),
              content: const Text('Are you sure you want to delete this expense?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Delete', style: TextStyle(color: AppColors.negative)),
                ),
              ],
            ),
          );
        }
      },
      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          expenseService.deleteExpense(expense.id, groupName: liveGroup.name);
        }
      },
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showExpenseDetails(context, liveGroup, expense),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Row(
              children: [
                // Icon Avatar
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.receipt_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),

                // Description & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.description,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Paid by $payerName',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text('•', style: TextStyle(color: AppColors.textMuted)),
                          const SizedBox(width: 6),
                          Text(
                            DateFormat('MMM dd').format(expense.date),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Amount
                Text(
                  '₹${expense.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showExpenseDetails(BuildContext context, Group liveGroup, Expense expense) {
    final List<String> participantDisplayNames = [];
    expense.splits.forEach((id, share) {
      participantDisplayNames.add(liveGroup.members[id]?.displayName ?? id);
    });

    final bool isAllIncluded = participantDisplayNames.isNotEmpty &&
        liveGroup.members.isNotEmpty &&
        participantDisplayNames.length >= liveGroup.members.length;

    final payerName = liveGroup.members[expense.paidById]?.displayName ?? expense.paidById;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                expense.description,
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddExpenseScreen(
                      groupId: liveGroup.id,
                      groupName: liveGroup.name,
                      expense: expense,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(),
              const SizedBox(height: 8),
              _buildDetailRow('Total Amount', '₹${expense.amount.toStringAsFixed(2)}', isBold: true),
              const SizedBox(height: 10),
              _buildDetailRow('Paid By', payerName),
              const SizedBox(height: 10),
              _buildDetailRow('Date', DateFormat('MMMM dd, yyyy').format(expense.date)),
              const SizedBox(height: 16),
              const Text(
                'Split With',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              if (isAllIncluded)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.groups_rounded, color: AppColors.primary, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'All Group Members (${liveGroup.membersList.length})',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                Text(
                  'Included (${participantDisplayNames.length} members):',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 180),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: participantDisplayNames.map((member) {
                        return Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: AvatarCircle(name: member, radius: 10),
                          label: Text(
                            member,
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddExpenseScreen(
                    groupId: liveGroup.id,
                    groupName: liveGroup.name,
                    expense: expense,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              fontSize: isBold ? 16 : 14,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
