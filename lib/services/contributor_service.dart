import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/contributor.dart';

/// CRUD operations and realtime streams for contributors and committee members.
class ContributorService {
  ContributorService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Contributor>> fetchBySeason(String seasonId) async {
    final rows = await _client
        .from('contributors')
        .select()
        .eq('season_id', seasonId)
        .order('created_at', ascending: false);
    return rows.map((e) => Contributor.fromJson(e)).toList();
  }

  Stream<List<Contributor>> streamBySeason(String seasonId) {
    return _client
        .from('contributors')
        .stream(primaryKey: ['id'])
        .eq('season_id', seasonId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((e) => Contributor.fromJson(e)).toList());
  }

  Future<Contributor> create({
    required String seasonId,
    required String nameMr,
    required String nameEn,
    required String phone,
    required String category,
    required String categoryCustom,
    required int expectedAmount,
    required bool isCommitteeMember,
  }) async {
    final userId = _client.auth.currentUser?.id;
    final row = await _client
        .from('contributors')
        .insert({
          'season_id': seasonId,
          'name_mr': nameMr.trim(),
          'name_en': nameEn.trim(),
          'phone': phone.trim(),
          'category': category,
          'category_custom': categoryCustom.trim(),
          'expected_amount': expectedAmount,
          'paid_amount': 0,
          'is_committee_member': isCommitteeMember,
          'created_by': userId,
        })
        .select()
        .single();
    return Contributor.fromJson(row);
  }

  Future<Contributor> update({
    required Contributor before,
    required String nameMr,
    required String nameEn,
    required String phone,
    required String category,
    required String categoryCustom,
    required int expectedAmount,
    required bool isCommitteeMember,
  }) async {
    if (expectedAmount < before.paidAmount) {
      throw ArgumentError('Expected amount cannot be less than amount already paid.');
    }
    final row = await _client
        .from('contributors')
        .update({
          'name_mr': nameMr.trim(),
          'name_en': nameEn.trim(),
          'phone': phone.trim(),
          'category': category,
          'category_custom': categoryCustom.trim(),
          'expected_amount': expectedAmount,
          'is_committee_member': isCommitteeMember,
        })
        .eq('id', before.id)
        .select()
        .single();

    await _client.from('entry_history').insert({
      'season_id': before.seasonId,
      'kind': 'contributor',
      'entry_id': before.id,
      'receipt_number': '',
      'before_snapshot': {
        'name_mr': before.nameMr,
        'name_en': before.nameEn,
        'phone': before.phone,
        'category': before.category,
        'category_custom': before.categoryCustom,
        'expected_amount': before.expectedAmount,
        'is_committee_member': before.isCommitteeMember,
      },
      'after_snapshot': {
        'name_mr': nameMr.trim(),
        'name_en': nameEn.trim(),
        'phone': phone.trim(),
        'category': category,
        'category_custom': categoryCustom.trim(),
        'expected_amount': expectedAmount,
        'is_committee_member': isCommitteeMember,
      },
      'changed_by': _client.auth.currentUser?.id,
    });

    return Contributor.fromJson(row);
  }

  Future<void> delete(String id) async {
    // Delete linked receipts and payments first to avoid FK constraint errors
    await _client.from('contribution_payments').delete().eq('contributor_id', id);
    await _client.from('contributors').delete().eq('id', id);
  }
}
