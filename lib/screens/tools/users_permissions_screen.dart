import 'package:flutter/material.dart';

import '../../core/config/app_permissions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../models/user_profile.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';

/// Admin-only screen to approve/reject users and toggle granular permissions.
class UsersPermissionsScreen extends StatefulWidget {
  const UsersPermissionsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<UsersPermissionsScreen> createState() => _UsersPermissionsScreenState();
}

class _UsersPermissionsScreenState extends State<UsersPermissionsScreen> {
  List<UserProfile> _users = [];
  bool _loading = true;
  String? _error;
  String _filter = 'all'; // all, pending, approved, rejected

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.controller.userManagementService.fetchAllUsers();
      if (mounted) setState(() => _users = list);
    } catch (e) {
      if (mounted) setState(() => _error = ErrorFormatter.friendly(e, isEnglish: widget.controller.l10n.isEnglish));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEditSheet(UserProfile user) async {
    final l10n = widget.controller.l10n;
    final isSelf = user.id == widget.controller.auth.currentUser?.id;

    String status = user.approvalStatus;
    String role = user.role;
    final perms = <String, bool>{
      for (final p in AppPermissions.all) p.key: user.permissions[p.key] == true,
    };

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      user.fullName.isNotEmpty ? user.fullName : user.email,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.wine),
                    ),
                    Text(user.email, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: InputDecoration(labelText: l10n.t('स्थिती', 'Approval status')),
                      items: [
                        DropdownMenuItem(value: 'pending', child: Text(l10n.t('प्रतीक्षेत (Pending)', 'Pending'))),
                        DropdownMenuItem(value: 'approved', child: Text(l10n.t('मंजूर (Approved)', 'Approved'))),
                        DropdownMenuItem(value: 'rejected', child: Text(l10n.t('नाकारले / बंद', 'Rejected / Disabled'))),
                      ],
                      onChanged: isSelf ? null : (v) => setSheetState(() => status = v ?? status),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: AppPermissions.roles.any((r) => r.key == role) ? role : 'member',
                      decoration: InputDecoration(labelText: l10n.t('भूमिका (Role Preset)', 'Role preset')),
                      items: AppPermissions.roles
                          .map((r) => DropdownMenuItem(
                                value: r.key,
                                child: Text(r.label(isEnglish: l10n.isEnglish)),
                              ))
                          .toList(),
                      onChanged: isSelf
                          ? null
                          : (v) {
                              if (v == null) return;
                              final defaults = AppPermissions.defaultsForRole(v);
                              setSheetState(() {
                                role = v;
                                perms
                                  ..clear()
                                  ..addAll(defaults);
                              });
                            },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.t('Permissions (चालू / बंद करा)', 'Permissions (toggle ON/OFF)'),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppTheme.ink),
                    ),
                    const SizedBox(height: 6),
                    ...AppPermissions.all.map((p) {
                      final lockedAdmin = role == 'admin';
                      return SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.label(isEnglish: l10n.isEnglish), style: const TextStyle(fontSize: 13.5)),
                        value: lockedAdmin ? true : (perms[p.key] ?? false),
                        onChanged: (isSelf || lockedAdmin)
                            ? null
                            : (v) => setSheetState(() => perms[p.key] = v),
                      );
                    }),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(l10n.cancel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSelf ? null : () => Navigator.pop(ctx, true),
                            child: Text(l10n.save),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (saved != true || isSelf) return;

    try {
      await widget.controller.userManagementService.updateUserAccess(
        userId: user.id,
        approvalStatus: status,
        role: role,
        permissions: role == 'admin' ? AppPermissions.defaultsForRole('admin') : perms,
      );
      await _loadUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('User permissions अपडेट झाले.', 'User permissions updated.'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  Color _statusColor(String status) => switch (status) {
        'approved' => AppTheme.good,
        'rejected' => AppTheme.bad,
        _ => const Color(0xFFB4690E),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = widget.controller.l10n;
    final pendingCount = _users.where((u) => u.isPending).length;
    final filtered = _users.where((u) => _filter == 'all' || u.approvalStatus == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('Users आणि Permissions', 'Users & Permissions')),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadUsers),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ErrorStateView(
                      message: _error!,
                      retryLabel: l10n.retry,
                      onRetry: _loadUsers,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text('${l10n.all} (${_users.length})'),
                          selected: _filter == 'all',
                          onSelected: (_) => setState(() => _filter = 'all'),
                        ),
                        ChoiceChip(
                          label: Text('${l10n.pending} ($pendingCount)'),
                          selected: _filter == 'pending',
                          onSelected: (_) => setState(() => _filter = 'pending'),
                        ),
                        ChoiceChip(
                          label: Text(l10n.t('मंजूर', 'Approved')),
                          selected: _filter == 'approved',
                          onSelected: (_) => setState(() => _filter = 'approved'),
                        ),
                        ChoiceChip(
                          label: Text(l10n.t('बंद', 'Rejected')),
                          selected: _filter == 'rejected',
                          onSelected: (_) => setState(() => _filter = 'rejected'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (filtered.isEmpty)
                      EmptyStateView(message: l10n.t('या यादीत कोणीही user नाही.', 'No users found in this filter.'))
                    else
                      ...filtered.map((u) {
                        final color = _statusColor(u.approvalStatus);
                        final isSelf = u.id == widget.controller.auth.currentUser?.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              onTap: () => _openEditSheet(u),
                              leading: CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.14),
                                child: Icon(
                                  u.isAdmin ? Icons.admin_panel_settings_outlined : Icons.person_outline,
                                  color: color,
                                ),
                              ),
                              title: Text(
                                '${u.fullName.isNotEmpty ? u.fullName : u.email}${isSelf ? ' (You)' : ''}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (u.email.isNotEmpty)
                                    Text(u.email, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${u.role.toUpperCase()}  •  ${u.approvalStatus.toUpperCase()}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
                                  ),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
    );
  }
}
