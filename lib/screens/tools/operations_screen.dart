import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/formatters.dart';
import '../../models/operations_models.dart';
import '../../state/app_controller.dart';
import '../../widgets/state_views.dart';

enum OperationKind { events, tasks, volunteers, inventory }

class OperationsScreen extends StatelessWidget {
  const OperationsScreen({
    super.key,
    required this.controller,
    required this.kind,
  });

  final AppController controller;
  final OperationKind kind;

  String _title() {
    final l10n = controller.l10n;
    return switch (kind) {
      OperationKind.events => l10n.t('कार्यक्रम', 'Events'),
      OperationKind.tasks => l10n.t('कामे', 'Tasks'),
      OperationKind.volunteers => l10n.t('कार्यकर्ते', 'Volunteers'),
      OperationKind.inventory => l10n.t('साहित्य', 'Inventory'),
    };
  }

  Future<void> _showForm(BuildContext context, {dynamic existing}) async {
    final l10n = controller.l10n;
    final seasonId = controller.activeSeason?.id;
    if (seasonId == null) return;

    final primaryCtrl = TextEditingController(
      text: switch (existing) {
        MandalEvent e => e.title,
        MandalTask t => t.title,
        Volunteer v => v.name,
        InventoryItem i => i.name,
        _ => '',
      },
    );
    final secondaryCtrl = TextEditingController(
      text: switch (existing) {
        MandalEvent e => e.location,
        Volunteer v => v.role,
        InventoryItem i => i.condition,
        _ => '',
      },
    );
    final extraCtrl = TextEditingController(
      text: switch (existing) {
        MandalEvent e => e.eventTime,
        Volunteer v => v.phone,
        InventoryItem i => '${i.quantity}',
        _ => kind == OperationKind.inventory ? '1' : '',
      },
    );
    String status = existing is MandalTask ? existing.status : 'open';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('${_title()} ${existing == null ? l10n.t('जोडा', 'Add') : l10n.edit}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: primaryCtrl,
                  decoration: InputDecoration(
                    labelText: switch (kind) {
                      OperationKind.events => l10n.t('कार्यक्रमाचे नाव', 'Event name'),
                      OperationKind.tasks => l10n.t('कामाचे नाव', 'Task name'),
                      OperationKind.volunteers => l10n.t('नाव', 'Name'),
                      OperationKind.inventory => l10n.t('साहित्याचे नाव', 'Item name'),
                    },
                  ),
                ),
                if (kind != OperationKind.tasks) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: secondaryCtrl,
                    decoration: InputDecoration(
                      labelText: switch (kind) {
                        OperationKind.events => l10n.t('ठिकाण', 'Location'),
                        OperationKind.volunteers => l10n.t('जबाबदारी', 'Responsibility'),
                        OperationKind.inventory => l10n.t('स्थिती', 'Condition'),
                        _ => '',
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: extraCtrl,
                    keyboardType: kind == OperationKind.inventory
                        ? TextInputType.number
                        : kind == OperationKind.volunteers
                            ? TextInputType.phone
                            : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: switch (kind) {
                        OperationKind.events => l10n.t('वेळ', 'Time'),
                        OperationKind.volunteers => l10n.t('मोबाइल (ऐच्छिक)', 'Mobile (optional)'),
                        OperationKind.inventory => l10n.t('संख्या', 'Quantity'),
                        _ => '',
                      },
                    ),
                  ),
                ],
                if (kind == OperationKind.tasks) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: InputDecoration(labelText: l10n.t('स्थिती', 'Status')),
                    items: [
                      DropdownMenuItem(value: 'open', child: Text(l10n.pending)),
                      DropdownMenuItem(value: 'done', child: Text(l10n.complete)),
                    ],
                    onChanged: (v) => setState(() => status = v ?? 'open'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
          ],
        ),
      ),
    );
    if (ok != true || primaryCtrl.text.trim().isEmpty) return;

    try {
      switch (kind) {
        case OperationKind.events:
          await controller.toolsService.saveEvent(
            id: existing is MandalEvent ? existing.id : null,
            seasonId: seasonId,
            title: primaryCtrl.text,
            titleMr: '',
            eventDate: existing is MandalEvent ? existing.eventDate : DateTime.now(),
            eventTime: extraCtrl.text,
            location: secondaryCtrl.text,
            locationMr: '',
          );
        case OperationKind.tasks:
          await controller.toolsService.saveTask(
            id: existing is MandalTask ? existing.id : null,
            seasonId: seasonId,
            title: primaryCtrl.text,
            titleMr: '',
            dueDate: existing is MandalTask ? existing.dueDate : DateTime.now(),
            status: status,
          );
        case OperationKind.volunteers:
          await controller.toolsService.saveVolunteer(
            id: existing is Volunteer ? existing.id : null,
            seasonId: seasonId,
            name: primaryCtrl.text,
            nameMr: '',
            role: secondaryCtrl.text,
            roleMr: '',
            phone: extraCtrl.text,
          );
        case OperationKind.inventory:
          await controller.toolsService.saveInventory(
            id: existing is InventoryItem ? existing.id : null,
            seasonId: seasonId,
            name: primaryCtrl.text,
            nameMr: '',
            quantity: int.tryParse(extraCtrl.text.trim()) ?? 1,
            condition: secondaryCtrl.text,
            conditionMr: '',
          );
      }
      await controller.refreshSeasonData();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  Future<void> _deleteItem(BuildContext context, String id) async {
    final l10n = controller.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete, style: const TextStyle(color: AppTheme.bad)),
        content: Text(l10n.confirmDelete),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.bad),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      switch (kind) {
        case OperationKind.events:
          await controller.toolsService.deleteEvent(id);
        case OperationKind.tasks:
          await controller.toolsService.deleteTask(id);
        case OperationKind.volunteers:
          await controller.toolsService.deleteVolunteer(id);
        case OperationKind.inventory:
          await controller.toolsService.deleteInventory(id);
      }
      await controller.refreshSeasonData();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorFormatter.friendly(e, isEnglish: l10n.isEnglish))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = controller.l10n;
        final items = switch (kind) {
          OperationKind.events => controller.events,
          OperationKind.tasks => controller.tasks,
          OperationKind.volunteers => controller.volunteers,
          OperationKind.inventory => controller.inventory,
        };

        return Scaffold(
          appBar: AppBar(title: Text(_title())),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.accent,
            foregroundColor: Colors.white,
            onPressed: () => _showForm(context),
            icon: const Icon(Icons.add),
            label: Text(l10n.addNew),
          ),
          body: SafeArea(
            top: false,
            child: items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: EmptyStateView(message: l10n.t('अजून नोंदी नाहीत.', 'No entries yet.')),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    final id = switch (item) {
                      MandalEvent e => e.id,
                      MandalTask t => t.id,
                      Volunteer v => v.id,
                      InventoryItem inv => inv.id,
                      _ => '',
                    };
                    final title = switch (item) {
                      MandalEvent e => e.displayTitle(isEnglish: l10n.isEnglish),
                      MandalTask t => t.displayTitle(isEnglish: l10n.isEnglish),
                      Volunteer v => v.displayName(isEnglish: l10n.isEnglish),
                      InventoryItem inv => inv.displayName(isEnglish: l10n.isEnglish),
                      _ => '',
                    };
                    final subtitle = switch (item) {
                      MandalEvent e =>
                        [Formatters.shortDate(e.eventDate), e.eventTime, e.location].where((s) => s.isNotEmpty).join(' · '),
                      MandalTask t =>
                        [Formatters.shortDate(t.dueDate), t.status == 'done' ? l10n.complete : l10n.pending].where((s) => s.isNotEmpty).join(' · '),
                      Volunteer v => [v.role, v.phone].where((s) => s.isNotEmpty).join(' · '),
                      InventoryItem inv =>
                        '${l10n.t('संख्या', 'Qty')} ${inv.quantity}${inv.condition.isNotEmpty ? ' · ${inv.condition}' : ''}',
                      _ => '',
                    };

                    return Card(
                      child: ListTile(
                        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: subtitle.isNotEmpty ? Text(subtitle, style: const TextStyle(color: AppTheme.muted, fontSize: 12)) : null,
                        onTap: () => _showForm(context, existing: item),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppTheme.bad),
                          onPressed: () => _deleteItem(context, id),
                        ),
                      ),
                    );
                  },
                ),
        ),
        );
      },
    );
  }
}
