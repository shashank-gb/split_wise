import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:split_wise/firebase/expense_service.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/models/app_user.dart';
import 'package:split_wise/models/expense.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/services/ad_frequency_manager.dart';
import 'package:split_wise/services/ad_manager.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/services/user_service.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';

class _MemberEntry {
  final String id;
  final GroupMember member;
  _MemberEntry(this.id, this.member);
}

class AddExpenseScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final Expense? expense;
  final int? groupTxCount;

  const AddExpenseScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    this.expense,
    this.groupTxCount,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _paidByController = TextEditingController();

  final List<_MemberEntry> _friendsInThisGroup = List.empty(growable: true);
  late Stream<Map<String, GroupMember>> _groupMembersStream = const Stream.empty();

  _MemberEntry? _selectedPayer;
  bool _splitEqually = true;
  final List<_MemberEntry> _selectedFriends = [];
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _selectedPayer = _MemberEntry(
        user.uid,
        GroupMember(displayName: user.displayName ?? 'You', isClaimed: true, photoUrl: user.photoURL),
      );
    }

    if (widget.expense != null) {
      final exp = widget.expense!;
      _descriptionController.text = exp.description;
      _amountController.text = exp.amount.toStringAsFixed(2);
      _selectedDate = exp.date;
      _dateController.text = DateFormat('MMM dd, yyyy').format(_selectedDate);

      _paidByController.text = (user != null && exp.paidById == user.uid) ? 'You' : exp.paidById;
      _splitEqually = true;
    } else {
      _dateController.text = DateFormat('MMM dd, yyyy').format(_selectedDate);
      _paidByController.text = 'You';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final groupService = Provider.of<GroupService>(context, listen: false);
    _groupMembersStream = groupService.getGroupMembersByGroupId(widget.groupId).asBroadcastStream();

    _groupMembersStream.listen((membersMap) {
      if (mounted) {
        setState(() {
          _friendsInThisGroup.clear();
          membersMap.forEach((id, m) {
            _friendsInThisGroup.add(_MemberEntry(id, m));
          });

          if (widget.expense != null && _selectedFriends.isEmpty) {
            final exp = widget.expense!;
            for (final entry in _friendsInThisGroup) {
              if (exp.splits.containsKey(entry.id)) {
                _selectedFriends.add(entry);
              }
            }
          } else if (!_splitEqually && _selectedFriends.isEmpty) {
            _selectedFriends.addAll(_friendsInThisGroup);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    _paidByController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.expense != null;
    final currentUser = FirebaseAuth.instance.currentUser;

    final user = UserService.instance.currentUser;
    final plan = user?.effectivePlan ?? SubscriptionPlan.free;
    final maxTx = AppConfigService.instance.currentConfig.maxTxPerGroupForPlan(plan);
    final currentTx = widget.groupTxCount ?? 0;

    final bool showWarningBanner = maxTx != -1 && !isEditing && currentTx >= (maxTx * 0.8).floor();
    final int remainingTx = maxTx - currentTx;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Expense' : 'Add Expense'),
        actions: [
          _isSubmitting
              ? const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.check_rounded, color: AppColors.primary, size: 28),
                  onPressed: _saveExpense,
                ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            // Group Target Badge Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.group_outlined, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text(
                    'Group: ${widget.groupName}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Subtle Warning Banner when usage reaches 80% of tier limit
            if (showWarningBanner) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$remainingTx transactions remaining for ${plan.name.toUpperCase()} plan (limit: $maxTx)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 12),

            // Prominent Amount Input Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const Text(
                      'Enter Amount',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Text(
                          '₹ ',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        IntrinsicWidth(
                          child: TextFormField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                            decoration: const InputDecoration(
                              hintText: '0.00',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Required';
                              }
                              if (double.tryParse(value.trim()) == null) {
                                return 'Invalid number';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Description Input
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'What was this expense for?',
                prefixIcon: Icon(Icons.description_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a description';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Date Picker Field
            TextFormField(
              controller: _dateController,
              decoration: const InputDecoration(
                labelText: 'Date',
                prefixIcon: Icon(Icons.calendar_today_outlined),
                suffixIcon: Icon(Icons.arrow_drop_down_rounded),
              ),
              readOnly: true,
              onTap: () => _selectDate(context),
            ),
            const SizedBox(height: 16),

            // Paid By Field Picker
            StreamBuilder<Map<String, GroupMember>>(
              stream: _groupMembersStream,
              builder: (context, snapshot) {
                final membersMap = snapshot.data ?? {};
                final entries = membersMap.entries.map((e) => _MemberEntry(e.key, e.value)).toList();

                return TextFormField(
                  controller: _paidByController,
                  decoration: const InputDecoration(
                    labelText: 'Paid by',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                    suffixIcon: Icon(Icons.arrow_drop_down_rounded),
                  ),
                  readOnly: true,
                  onTap: () async {
                    final selected = await showModalBottomSheet<_MemberEntry>(
                      context: context,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      builder: (context) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Who Paid?',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...entries.map((entry) {
                                final isYou = currentUser != null && entry.id == currentUser.uid;
                                final name = isYou ? '${entry.member.displayName} (You)' : entry.member.displayName;
                                return ListTile(
                                  leading: AvatarCircle(name: entry.member.displayName, radius: 18),
                                  title: Text(name),
                                  onTap: () => Navigator.pop(context, entry),
                                );
                              }),
                            ],
                          ),
                        );
                      },
                    );
                    if (selected != null) {
                      setState(() {
                        _selectedPayer = selected;
                        final isYou = currentUser != null && selected.id == currentUser.uid;
                        _paidByController.text = isYou ? 'You' : selected.member.displayName;
                      });
                    }
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select who paid';
                    }
                    return null;
                  },
                );
              },
            ),
            const SizedBox(height: 24),

            // Split Equally Switch
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SwitchListTile(
                  title: const Text(
                    'Split equally',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: const Text(
                    'Divide cost evenly among group members',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  activeColor: AppColors.primary,
                  value: _splitEqually,
                  onChanged: (value) {
                    setState(() {
                      _splitEqually = value;
                      if (value) {
                        _selectedFriends.clear();
                      } else {
                        _selectedFriends.clear();
                        _selectedFriends.addAll(_friendsInThisGroup);
                      }
                    });
                  },
                ),
              ),
            ),

            // Selective Friends list if Split Equally is turned off
            if (!_splitEqually)
              Card(
                margin: const EdgeInsets.only(top: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select members to split with:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_friendsInThisGroup.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.0),
                          child: Center(
                            child: CircularProgressIndicator(color: AppColors.primary),
                          ),
                        )
                      else
                        ..._friendsInThisGroup.map((entry) {
                          final isSelected = _selectedFriends.any((m) => m.id == entry.id);
                          final isYou = currentUser != null && entry.id == currentUser.uid;
                          final displayName = isYou ? '${entry.member.displayName} (You)' : entry.member.displayName;

                          return CheckboxListTile(
                            activeColor: AppColors.primary,
                            secondary: AvatarCircle(name: entry.member.displayName, radius: 16),
                            title: Text(displayName),
                            value: isSelected,
                            onChanged: (bool? value) {
                              setState(() {
                                if (value == true) {
                                  if (!_selectedFriends.any((m) => m.id == entry.id)) {
                                    _selectedFriends.add(entry);
                                  }
                                } else {
                                  _selectedFriends.removeWhere((m) => m.id == entry.id);
                                }
                              });
                            },
                          );
                        }),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 32),

            // Save Expense Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _saveExpense,
                icon: const Icon(Icons.check_rounded),
                label: Text(isEditing ? 'Update Expense' : 'Save Expense'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('MMM dd, yyyy').format(picked);
      });
    }
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_splitEqually && _selectedFriends.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one member to split with')),
      );
      return;
    }

    final user = UserService.instance.currentUser;
    final plan = user?.effectivePlan ?? SubscriptionPlan.free;
    final maxTx = AppConfigService.instance.currentConfig.maxTxPerGroupForPlan(plan);
    final currentTx = widget.groupTxCount ?? 0;

    if (widget.expense == null && maxTx != -1 && currentTx >= maxTx) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Transaction Limit Reached'),
            ],
          ),
          content: Text('This group has reached the limit of $maxTx transactions for your ${plan.name.toUpperCase()} plan.\n\nUpgrade to Lite or Pro in Account Settings to add more bills!'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final expenseService = Provider.of<ExpenseService>(context, listen: false);
      final currentUser = FirebaseAuth.instance.currentUser;

      final payerId = _selectedPayer?.id ?? currentUser?.uid ?? 'payer';
      final double totalAmount = double.parse(_amountController.text.trim());

      final List<_MemberEntry> participants = _splitEqually ? _friendsInThisGroup : _selectedFriends;
      final double share = participants.isNotEmpty ? totalAmount / participants.length : totalAmount;

      final Map<String, double> splitsMap = {
        for (final entry in participants) entry.id: share
      };

      if (widget.expense != null) {
        await expenseService.updateExpense(
          expenseId: widget.expense!.id,
          groupId: widget.groupId,
          groupName: widget.groupName,
          description: _descriptionController.text.trim(),
          amount: totalAmount,
          date: _selectedDate,
          paidById: payerId,
          splits: splitsMap,
        );
      } else {
        await expenseService.addExpense(
          groupId: widget.groupId,
          groupName: widget.groupName,
          description: _descriptionController.text.trim(),
          amount: totalAmount,
          date: _selectedDate,
          paidById: payerId,
          splits: splitsMap,
        );
      }

      final bool shouldShowAd = await AdFrequencyManager.instance.recordTransactionAndShouldShowInterstitial();
      if (shouldShowAd) {
        AdManager.instance.showInterstitial();
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save expense: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
