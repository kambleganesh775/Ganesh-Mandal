import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/config/app_constants.dart';
import '../core/utils/formatters.dart';
import '../models/expense.dart';

/// Handles Supabase Storage uploads for private expense bill photos.
class StorageService {
  StorageService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  static const _uuid = Uuid();

  Future<String> uploadBillImage({
    required String seasonId,
    required Uint8List bytes,
    required String extension,
  }) async {
    if (bytes.length > AppConstants.maxBillBytes) {
      throw ArgumentError('Bill image must be 2 MB or smaller.');
    }
    final safeExt = switch (extension.toLowerCase().replaceAll('.', '')) {
      'png' => 'png',
      'webp' => 'webp',
      _ => 'jpg',
    };
    final contentType = switch (safeExt) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final path = '$seasonId/${_uuid.v4()}.$safeExt';
    await _client.storage.from(AppConstants.billsBucketName).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }

  Future<String> createSignedBillUrl(String storagePath, {int expiresInSeconds = 300}) {
    return _client.storage
        .from(AppConstants.billsBucketName)
        .createSignedUrl(storagePath, expiresInSeconds);
  }

  Future<void> deleteBillImage(String storagePath) async {
    if (storagePath.isEmpty) return;
    await _client.storage.from(AppConstants.billsBucketName).remove([storagePath]);
  }
}

/// CRUD operations for expenses (with optional bill photo upload and edit history).
class ExpenseService {
  ExpenseService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Expense>> fetchBySeason(String seasonId) async {
    final rows = await _client
        .from('expenses')
        .select()
        .eq('season_id', seasonId)
        .order('expense_date', ascending: false)
        .order('created_at', ascending: false);
    return rows.map((e) => Expense.fromJson(e)).toList();
  }

  Future<Expense> create({
    required String seasonId,
    required String nameMr,
    required String nameEn,
    required int amount,
    required String category,
    required String paymentMode,
    DateTime? expenseDate,
    String? billStoragePath,
  }) async {
    final row = await _client
        .from('expenses')
        .insert({
          'season_id': seasonId,
          'name_mr': nameMr.trim(),
          'name_en': nameEn.trim(),
          'amount': amount,
          'category': category,
          'payment_mode': paymentMode,
          'expense_date': expenseDate != null ? Formatters.isoDate(expenseDate) : null,
          'bill_storage_path': billStoragePath,
          'created_by': _client.auth.currentUser?.id,
        })
        .select()
        .single();
    return Expense.fromJson(row);
  }

  Future<Expense> update({
    required Expense before,
    required String nameMr,
    required String nameEn,
    required int amount,
    required String category,
    required String paymentMode,
    DateTime? expenseDate,
    String? billStoragePath,
  }) async {
    final row = await _client
        .from('expenses')
        .update({
          'name_mr': nameMr.trim(),
          'name_en': nameEn.trim(),
          'amount': amount,
          'category': category,
          'payment_mode': paymentMode,
          'expense_date': expenseDate != null ? Formatters.isoDate(expenseDate) : null,
          'bill_storage_path': billStoragePath,
        })
        .eq('id', before.id)
        .select()
        .single();

    await _client.from('entry_history').insert({
      'season_id': before.seasonId,
      'kind': 'expense',
      'entry_id': before.id,
      'receipt_number': '',
      'before_snapshot': {
        'name_mr': before.nameMr,
        'name_en': before.nameEn,
        'amount': before.amount,
        'category': before.category,
        'payment_mode': before.paymentMode,
        'expense_date': before.expenseDate != null ? Formatters.isoDate(before.expenseDate!) : '',
        'has_bill': before.hasBill,
      },
      'after_snapshot': {
        'name_mr': nameMr.trim(),
        'name_en': nameEn.trim(),
        'amount': amount,
        'category': category,
        'payment_mode': paymentMode,
        'expense_date': expenseDate != null ? Formatters.isoDate(expenseDate) : '',
        'has_bill': billStoragePath != null && billStoragePath.isNotEmpty,
      },
      'changed_by': _client.auth.currentUser?.id,
    });

    return Expense.fromJson(row);
  }

  Future<void> delete(Expense expense) async {
    await _client.from('expenses').delete().eq('id', expense.id);
    if (expense.hasBill) {
      await StorageService(_client).deleteBillImage(expense.billStoragePath!);
    }
  }
}
