import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:split_wise/firebase/group_service.dart';
import 'package:split_wise/models/app_user.dart';
import 'package:split_wise/models/group.dart';
import 'package:split_wise/models/group_member.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/services/user_service.dart';
import 'package:split_wise/theme/app_theme.dart';
import 'package:split_wise/theme/custom_widgets.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _friendNameController = TextEditingController();
  final _friendEmailController = TextEditingController();
  final _friendPhoneController = TextEditingController();

  GroupType _selectedType = GroupType.trip;

  final Map<String, GroupMember> _selectedMembersMap = {};
  Map<String, GroupMember> _availableFriendsMap = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAvailableFriends();
  }

  Future<void> _loadAvailableFriends() async {
    try {
      final groupService = Provider.of<GroupService>(context, listen: false);
      final Map<String, GroupMember> friends = await groupService.getAllMembersFromAllGroupsAsFriends();
      if (mounted) {
        setState(() {
          _availableFriendsMap = friends;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _friendNameController.dispose();
    _friendEmailController.dispose();
    _friendPhoneController.dispose();
    super.dispose();
  }

  Future<void> _addCustomMember() async {
    final name = _friendNameController.text.trim();
    final email = _friendEmailController.text.trim();
    final phone = _friendPhoneController.text.trim();

    if (name.isNotEmpty) {
      final groupService = Provider.of<GroupService>(context, listen: false);
      final MapEntry<String, GroupMember> entry = await groupService.resolveOrBuildMember(
        displayName: name,
        email: email.isNotEmpty ? email : null,
        phone: phone.isNotEmpty ? phone : null,
      );

      if (!_selectedMembersMap.containsKey(entry.key)) {
        setState(() {
          _selectedMembersMap[entry.key] = entry.value;
          _friendNameController.clear();
          _friendEmailController.clear();
          _friendPhoneController.clear();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New Group'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header description
              const Text(
                'Group Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Enter details and choose members to start splitting expenses.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),

              // Group Name & Type Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Group Name',
                          hintText: 'e.g., Summer Trip, Apartment 4B',
                          prefixIcon: Icon(Icons.group_work_outlined, color: AppColors.primary),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Please enter a group name' : null,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Group Type',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildTypeOption(GroupType.trip, 'Trip', Icons.flight_takeoff_rounded, AppColors.tripColor),
                          _buildTypeOption(GroupType.home, 'Home', Icons.home_rounded, AppColors.homeColor),
                          _buildTypeOption(GroupType.couple, 'Couple', Icons.favorite_rounded, AppColors.coupleColor),
                          _buildTypeOption(GroupType.other, 'Other', Icons.groups_rounded, AppColors.otherColor),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Add Members Card Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add Members (Optional)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Add friends by name and optional email/phone for auto-discovery.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 14),

                      // Manual Add Member Inputs
                      TextField(
                        controller: _friendNameController,
                        decoration: const InputDecoration(
                          labelText: 'Friend Name',
                          hintText: 'e.g., Alice',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _friendEmailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email (Optional)',
                                hintText: 'alice@example.com',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _friendPhoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone (Optional)',
                                hintText: '+1234567890',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _addCustomMember,
                          icon: const Icon(Icons.person_add_rounded, size: 18),
                          label: const Text('Add Member'),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Selected Members Chips
                      if (_selectedMembersMap.isNotEmpty) ...[
                        const Text(
                          'Selected Members:',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _selectedMembersMap.entries.map((entry) {
                            final member = entry.value;
                            return Chip(
                              avatar: AvatarCircle(name: member.displayName, radius: 12),
                              label: Text(member.isClaimed ? member.displayName : '${member.displayName} (Pending)'),
                              deleteIcon: const Icon(Icons.close_rounded, size: 16),
                              onDeleted: () {
                                setState(() {
                                  _selectedMembersMap.remove(entry.key);
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Available Friends Checklist
                      if (_availableFriendsMap.isNotEmpty) ...[
                        const Text(
                          'Select from Existing Friends:',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _availableFriendsMap.length,
                          itemBuilder: (context, index) {
                            final key = _availableFriendsMap.keys.elementAt(index);
                            final friend = _availableFriendsMap[key]!;
                            final isSelected = _selectedMembersMap.containsKey(key);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              activeColor: AppColors.primary,
                              secondary: AvatarCircle(name: friend.displayName, radius: 16),
                              title: Text(friend.displayName),
                              value: isSelected,
                              onChanged: (bool? value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedMembersMap[key] = friend;
                                  } else {
                                    _selectedMembersMap.remove(key);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Create Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _createGroup,
                  icon: const Icon(Icons.check_rounded),
                  label: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text('Create Group'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeOption(GroupType value, String label, IconData icon, Color categoryColor) {
    final isSelected = _selectedType == value;
    return InkWell(
      onTap: () => setState(() => _selectedType = value),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? categoryColor.withValues(alpha: 0.15) : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? categoryColor : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? categoryColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? categoryColor : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createGroup() async {
    if (_formKey.currentState!.validate()) {
      final user = UserService.instance.currentUser;
      final plan = user?.effectivePlan ?? SubscriptionPlan.free;
      final maxGroups = AppConfigService.instance.currentConfig.maxGroupsForPlan(plan);

      if (maxGroups != -1) {
        final groupService = Provider.of<GroupService>(context, listen: false);
        final existingGroups = await groupService.getGroups().first;
        if (existingGroups.length >= maxGroups) {
          if (mounted) {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: const Row(
                  children: [
                    Icon(Icons.workspace_premium_rounded, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text('Group Limit Reached'),
                  ],
                ),
                content: Text('Your ${plan.name.toUpperCase()} plan is limited to $maxGroups groups.\n\nUpgrade to Lite or Pro in Account Settings to create more groups!'),
                actions: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          }
          return;
        }
      }

      setState(() => _isLoading = true);
      try {
        final groupService = Provider.of<GroupService>(context, listen: false);
        final groupId = await groupService.createGroup(
          name: _nameController.text.trim(),
          type: _selectedType,
          initialMembersMap: _selectedMembersMap,
        );
        if (mounted) {
          Navigator.pop(context, groupId);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error creating group: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }
}
