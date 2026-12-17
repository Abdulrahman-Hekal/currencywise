import 'package:sqflite/sqflite.dart';

import '../../../core/utils/date_utils.dart';
import '../../models/exchange_rate_model.dart';
import '../../repositories/exchange_rate_cache_data_source.dart';
import '../database/app_database.dart';

class ExchangeRateCacheLocalDataSource implements ExchangeRateCacheDataSource {
  ExchangeRateCacheLocalDataSource({required this.appDatabase});

  final AppDatabase appDatabase;

  @override
  Future<ExchangeRateModel?> getLatestCachedRate({
    required String baseCode,
    required String quoteCode,
  }) async {
    final db = await appDatabase.database;

    final result = await db.query(
      'exchange_rates',
      where: 'base_code = ? AND quote_code = ?',
      whereArgs: [baseCode.toUpperCase(), quoteCode.toUpperCase()],
      orderBy: 'observation_date DESC, fetched_at DESC',
      limit: 1,
    );

    if (result.isEmpty) return null;

    return ExchangeRateModel.fromMap(result.first);
  }

  @override
  Future<ExchangeRateModel?> getCachedRateOnOrBefore({
    required String baseCode,
    required String quoteCode,
    required DateTime targetDate,
    int maxLookbackDays = 7,
  }) async {
    if (maxLookbackDays < 0) {
      throw ArgumentError.value(
        maxLookbackDays,
        'maxLookbackDays',
        'Must not be negative.',
      );
    }

    final db = await appDatabase.database;

    final targetDateString = AppDateUtils.toIsoDateString(targetDate);

    final earliestDateString = AppDateUtils.toIsoDateString(
      targetDate.subtract(Duration(days: maxLookbackDays)),
    );

    final result = await db.query(
      'exchange_rates',
      where: '''
        base_code = ?
        AND quote_code = ?
        AND observation_date <= ?
        AND observation_date >= ?
      ''',
      whereArgs: [
        baseCode.toUpperCase(),
        quoteCode.toUpperCase(),
        targetDateString,
        earliestDateString,
      ],
      orderBy: 'observation_date DESC, fetched_at DESC',
      limit: 1,
    );

    if (result.isEmpty) return null;

    return ExchangeRateModel.fromMap(result.first);
  }

  @override
  Future<void> upsertRate(ExchangeRateModel rate) async {
    final db = await appDatabase.database;

    await db.insert(
      'exchange_rates',
      rate.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<DateTime?> getLastSuccessfulFetchTime() async {
    final db = await appDatabase.database;

    final result = await db.rawQuery(
      'SELECT MAX(fetched_at) AS last_fetched_at FROM exchange_rates',
    );

    final lastFetchedAt = result.first['last_fetched_at'] as String?;

    if (lastFetchedAt == null) return null;

    return DateTime.parse(lastFetchedAt).toUtc();
  }

  @override
  Future<void> clearCache() async {
    final db = await appDatabase.database;

    await db.delete('exchange_rates');
  }
}
