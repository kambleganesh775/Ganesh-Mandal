import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/festival_season.dart';

/// Manages festival seasons (active year and archived years).
class SeasonService {
  SeasonService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<FestivalSeason>> fetchSeasons() async {
    final rows = await _client
        .from('festival_seasons')
        .select()
        .order('season_year', ascending: false);
    return rows.map((e) => FestivalSeason.fromJson(e)).toList();
  }

  /// Creates the very first festival season when the database is empty.
  Future<FestivalSeason> createInitialSeason({
    required int seasonYear,
    int openingBalance = 0,
  }) async {
    final row = await _client.rpc(
      'start_new_festival_season',
      params: {
        'p_new_year': seasonYear,
        'p_opening_balance': openingBalance,
      },
    );
    return FestivalSeason.fromJson(Map<String, dynamic>.from(row as Map));
  }

  /// Archives the current active season and starts a new one.
  Future<FestivalSeason> startNewSeason({
    required int newYear,
    required int openingBalance,
  }) {
    return createInitialSeason(
      seasonYear: newYear,
      openingBalance: openingBalance,
    );
  }

  /// Updates the opening balance (`शिल्लक`) of a festival season.
  Future<void> updateOpeningBalance({
    required String seasonId,
    required int openingBalance,
  }) async {
    await _client
        .from('festival_seasons')
        .update({'opening_balance': openingBalance})
        .eq('id', seasonId);
  }
}
