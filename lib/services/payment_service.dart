import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/formatters.dart';
import '../models/contribution_payment.dart';
import '../models/receipt_record.dart';

/// Handles atomic contribution payments and receipts via Supabase RPC & queries.
class PaymentService {
  PaymentService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<ContributionPayment>> fetchPayments(String seasonId) async {
    final rows = await _client
        .from('contribution_payments')
        .select()
        .eq('season_id', seasonId)
        .order('payment_date', ascending: false)
        .order('created_at', ascending: false);
    return rows.map((e) => ContributionPayment.fromJson(e)).toList();
  }

  Future<List<ReceiptRecord>> fetchReceipts(String seasonId) async {
    final rows = await _client
        .from('receipts')
        .select()
        .eq('season_id', seasonId)
        .order('created_at', ascending: false);
    return rows.map((e) => ReceiptRecord.fromJson(e)).toList();
  }

  Future<ReceiptRecord> recordPayment({
    required String seasonId,
    required String contributorId,
    required String payerNameMr,
    required String payerNameEn,
    required int amount,
    required String paymentMode,
    required DateTime paymentDate,
  }) async {
    final data = await _client.rpc(
      'record_contribution_payment',
      params: {
        'p_season_id': seasonId,
        'p_contributor_id': contributorId,
        'p_payer_name_mr': payerNameMr.trim(),
        'p_payer_name_en': payerNameEn.trim(),
        'p_amount': amount,
        'p_payment_mode': paymentMode,
        'p_payment_date': Formatters.isoDate(paymentDate),
      },
    );
    return ReceiptRecord.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<ContributionPayment> editPayment({
    required String paymentId,
    required String newContributorId,
    required String payerNameMr,
    required String payerNameEn,
    required int amount,
    required String paymentMode,
    required DateTime paymentDate,
  }) async {
    final data = await _client.rpc(
      'edit_contribution_payment',
      params: {
        'p_payment_id': paymentId,
        'p_new_contributor_id': newContributorId,
        'p_payer_name_mr': payerNameMr.trim(),
        'p_payer_name_en': payerNameEn.trim(),
        'p_amount': amount,
        'p_payment_mode': paymentMode,
        'p_payment_date': Formatters.isoDate(paymentDate),
      },
    );
    return ContributionPayment.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Deletes a payment, its linked receipt, and subtracts the amount back from the contributor.
  Future<void> deletePayment(ContributionPayment payment) async {
    // 1. Delete linked receipt first (if any)
    await _client.from('receipts').delete().eq('payment_id', payment.id);

    // 2. Delete the payment entry
    await _client.from('contribution_payments').delete().eq('id', payment.id);

    // 3. Recompute contributor's paid_amount safely from remaining payments
    final remaining = await _client
        .from('contribution_payments')
        .select('amount')
        .eq('contributor_id', payment.contributorId);
    final newPaid = remaining.fold<int>(
      0,
      (sum, row) => sum + ((row['amount'] as num?)?.toInt() ?? 0),
    );
    await _client
        .from('contributors')
        .update({'paid_amount': newPaid})
        .eq('id', payment.contributorId);
  }
}
