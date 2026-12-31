import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/formatters.dart';
import '../models/operations_models.dart';
import '../models/settings_and_audit.dart';

/// Services for Budgets, Settings, Change History, and Operations (Events/Tasks/Volunteers/Inventory).
class MandalToolsService {
  MandalToolsService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // --- Settings ---
  Future<MandalSettings> fetchSettings() async {
    final row = await _client
        .from('mandal_settings')
        .select()
        .eq('id', 1)
        .maybeSingle();
    if (row == null) {
      return const MandalSettings(
        upiId: '',
        payeeName: 'Gopal Krishna Nagar Rahivasi Mandal',
      );
    }
    return MandalSettings.fromJson(row);
  }

  Future<MandalSettings> saveUpiSettings({
    required String upiId,
    required String payeeName,
  }) async {
    final row = await _client
        .from('mandal_settings')
        .upsert({
          'id': 1,
          'upi_id': upiId.trim(),
          'payee_name': payeeName.trim(),
          'updated_by': _client.auth.currentUser?.id,
        })
        .select()
        .single();
    return MandalSettings.fromJson(row);
  }

  // --- Budgets ---
  Future<List<BudgetItem>> fetchBudgets(String seasonId) async {
    final rows = await _client.from('budgets').select().eq('season_id', seasonId);
    return rows.map((e) => BudgetItem.fromJson(e)).toList();
  }

  Future<void> upsertBudget({
    required String seasonId,
    required String category,
    required int plannedAmount,
  }) async {
    await _client.from('budgets').upsert(
      {
        'season_id': seasonId,
        'category': category,
        'planned_amount': plannedAmount,
        'updated_by': _client.auth.currentUser?.id,
      },
      onConflict: 'season_id,category',
    );
  }

  // --- Change History ---
  Future<List<EntryHistoryItem>> fetchHistory(String seasonId) async {
    final rows = await _client
        .from('entry_history')
        .select()
        .eq('season_id', seasonId)
        .order('changed_at', ascending: false)
        .limit(200);
    return rows.map((e) => EntryHistoryItem.fromJson(e)).toList();
  }

  // --- Volunteers ---
  Future<List<Volunteer>> fetchVolunteers(String seasonId) async {
    final rows = await _client
        .from('volunteers')
        .select()
        .eq('season_id', seasonId)
        .order('created_at', ascending: false);
    return rows.map((e) => Volunteer.fromJson(e)).toList();
  }

  Future<void> saveVolunteer({
    String? id,
    required String seasonId,
    required String name,
    required String nameMr,
    required String role,
    required String roleMr,
    required String phone,
  }) async {
    final data = {
      'season_id': seasonId,
      'name': name.trim(),
      'name_mr': nameMr.trim(),
      'role': role.trim(),
      'role_mr': roleMr.trim(),
      'phone': phone.trim(),
    };
    if (id == null) {
      await _client.from('volunteers').insert({...data, 'created_by': _client.auth.currentUser?.id});
    } else {
      await _client.from('volunteers').update(data).eq('id', id);
    }
  }

  Future<void> deleteVolunteer(String id) => _client.from('volunteers').delete().eq('id', id);

  // --- Events ---
  Future<List<MandalEvent>> fetchEvents(String seasonId) async {
    final rows = await _client
        .from('mandal_events')
        .select()
        .eq('season_id', seasonId)
        .order('event_date', ascending: true);
    return rows.map((e) => MandalEvent.fromJson(e)).toList();
  }

  Future<void> saveEvent({
    String? id,
    required String seasonId,
    required String title,
    required String titleMr,
    DateTime? eventDate,
    required String eventTime,
    required String location,
    required String locationMr,
    String? volunteerId,
  }) async {
    final data = {
      'season_id': seasonId,
      'title': title.trim(),
      'title_mr': titleMr.trim(),
      'event_date': eventDate != null ? Formatters.isoDate(eventDate) : null,
      'event_time': eventTime.trim(),
      'location': location.trim(),
      'location_mr': locationMr.trim(),
      'volunteer_id': volunteerId,
    };
    if (id == null) {
      await _client.from('mandal_events').insert({...data, 'created_by': _client.auth.currentUser?.id});
    } else {
      await _client.from('mandal_events').update(data).eq('id', id);
    }
  }

  Future<void> deleteEvent(String id) => _client.from('mandal_events').delete().eq('id', id);

  // --- Tasks ---
  Future<List<MandalTask>> fetchTasks(String seasonId) async {
    final rows = await _client
        .from('mandal_tasks')
        .select()
        .eq('season_id', seasonId)
        .order('due_date', ascending: true);
    return rows.map((e) => MandalTask.fromJson(e)).toList();
  }

  Future<void> saveTask({
    String? id,
    required String seasonId,
    required String title,
    required String titleMr,
    DateTime? dueDate,
    String? volunteerId,
    required String status,
  }) async {
    final data = {
      'season_id': seasonId,
      'title': title.trim(),
      'title_mr': titleMr.trim(),
      'due_date': dueDate != null ? Formatters.isoDate(dueDate) : null,
      'volunteer_id': volunteerId,
      'status': status,
    };
    if (id == null) {
      await _client.from('mandal_tasks').insert({...data, 'created_by': _client.auth.currentUser?.id});
    } else {
      await _client.from('mandal_tasks').update(data).eq('id', id);
    }
  }

  Future<void> deleteTask(String id) => _client.from('mandal_tasks').delete().eq('id', id);

  // --- Inventory ---
  Future<List<InventoryItem>> fetchInventory(String seasonId) async {
    final rows = await _client
        .from('inventory_items')
        .select()
        .eq('season_id', seasonId)
        .order('created_at', ascending: false);
    return rows.map((e) => InventoryItem.fromJson(e)).toList();
  }

  Future<void> saveInventory({
    String? id,
    required String seasonId,
    required String name,
    required String nameMr,
    required int quantity,
    required String condition,
    required String conditionMr,
  }) async {
    final data = {
      'season_id': seasonId,
      'name': name.trim(),
      'name_mr': nameMr.trim(),
      'quantity': quantity,
      'condition': condition.trim(),
      'condition_mr': conditionMr.trim(),
    };
    if (id == null) {
      await _client.from('inventory_items').insert({...data, 'created_by': _client.auth.currentUser?.id});
    } else {
      await _client.from('inventory_items').update(data).eq('id', id);
    }
  }

  Future<void> deleteInventory(String id) => _client.from('inventory_items').delete().eq('id', id);

  // --- TEMPORARY Testing Helper: Clear all records for a season ---
  Future<void> clearAllSeasonData(String seasonId) async {
    // Delete in strict FK-safe order
    await _client.from('receipts').delete().eq('season_id', seasonId);
    await _client.from('contribution_payments').delete().eq('season_id', seasonId);
    await _client.from('contributors').delete().eq('season_id', seasonId);
    await _client.from('expenses').delete().eq('season_id', seasonId);
    await _client.from('budgets').delete().eq('season_id', seasonId);
    await _client.from('mandal_events').delete().eq('season_id', seasonId);
    await _client.from('mandal_tasks').delete().eq('season_id', seasonId);
    await _client.from('volunteers').delete().eq('season_id', seasonId);
    await _client.from('inventory_items').delete().eq('season_id', seasonId);
    try {
      await _client.from('entry_history').delete().eq('season_id', seasonId);
    } catch (_) {
      // entry_history is append-only under default RLS; ignore if blocked
    }
    await _client
        .from('festival_seasons')
        .update({'receipt_seq': 0})
        .eq('id', seasonId);
  }
}
