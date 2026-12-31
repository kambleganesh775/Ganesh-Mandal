import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

/// Admin-only service to approve/reject users and manage granular permissions.
class UserManagementService {
  UserManagementService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<UserProfile>> fetchAllUsers() async {
    final rows = await _client
        .from('profiles')
        .select()
        .order('created_at', ascending: false);
    return rows.map((e) => UserProfile.fromJson(e)).toList();
  }

  Future<void> updateUserAccess({
    required String userId,
    required String approvalStatus, // 'pending', 'approved', 'rejected'
    required String role,
    required Map<String, bool> permissions,
  }) async {
    final updateData = <String, dynamic>{
      'approval_status': approvalStatus,
      'role': role,
      'permissions': permissions,
    };
    if (approvalStatus == 'approved') {
      updateData['approved_by'] = _client.auth.currentUser?.id;
      updateData['approved_at'] = DateTime.now().toUtc().toIso8601String();
    }
    await _client.from('profiles').update(updateData).eq('id', userId);
  }
}
