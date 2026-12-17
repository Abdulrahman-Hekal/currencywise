import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/constants/currency_metadata.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/models/exchange_rate_model.dart';
import '../../shared/repositories/exchange_rate_data_source.dart';

/// Remote exchange-rate client backed by the public Frankfurter API v2.
///
/// Only currency codes and calendar dates/ranges are ever transmitted
/// (PRD DATA-07).
class FrankfurterApiService implements ExchangeRateDataSource {
  FrankfurterApiService({
    required this._client,
    DateTime Function()? nowProvider,
    this._timeout = AppConstants.apiTimeout,
  }) : _nowProvider = nowProvider ?? _defaultNowUtc;

  final http.Client _client;
  final DateTime Function() _nowProvider;
  final Duration _timeout;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  @override
  Future<ExchangeRateModel> getLatestRate({
    required String base,
    required String quote,
  }) async {
    final normalizedBase = _normalizeCurrencyCode(base, paramName: 'base');
    final normalizedQuote = _normalizeCurrencyCode(quote, paramName: 'quote');

    final uri = Uri.https(
      AppConstants.frankfurterHost,
      '${AppConstants.frankfurterApiVersionPrefix}/rate/$normalizedBase/$normalizedQuote',
    );

    final response = await _get(uri);
    _throwIfNonSuccess(response);

    final decoded = _decodeJson(response);
    return _parseRateObject(
      decoded,
      statusCode: response.statusCode,
      expectedBase: normalizedBase,
      expectedQuote: normalizedQuote,
    );
  }

  @override
  Future<ExchangeRateModel> getRateForDate({
    required String base,
    required String quote,
    required DateTime date,
  }) async {
    final normalizedBase = _normalizeCurrencyCode(base, paramName: 'base');
    final normalizedQuote = _normalizeCurrencyCode(quote, paramName: 'quote');
    final targetDay = DateTime(date.year, date.month, date.day);

    final uri = Uri.https(
      AppConstants.frankfurterHost,
      '${AppConstants.frankfurterApiVersionPrefix}/rate/$normalizedBase/$normalizedQuote',
      {'date': AppDateUtils.toIsoDateString(targetDay)},
    );

    final response = await _get(uri);
    _throwIfNonSuccess(response);

    final decoded = _decodeJson(response);
    final parsed = _parseRateObject(
      decoded,
      statusCode: response.statusCode,
      expectedBase: normalizedBase,
      expectedQuote: normalizedQuote,
    );

    if (parsed.observationDate.isAfter(targetDay)) {
      throw const AppException(
        RateUnavailableFailure(
          technicalDetail:
              'Exchange-rate provider returned a future observation date.',
        ),
      );
    }

    return parsed;
  }

  @override
  Future<ExchangeRateModel?> getMostRecentRateInRange({
    required String base,
    required String quote,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final normalizedBase = _normalizeCurrencyCode(base, paramName: 'base');
    final normalizedQuote = _normalizeCurrencyCode(quote, paramName: 'quote');
    final fromDay = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final toDay = DateTime(toDate.year, toDate.month, toDate.day);

    if (fromDay.isAfter(toDay)) {
      return null;
    }

    final uri = Uri.https(
      AppConstants.frankfurterHost,
      '${AppConstants.frankfurterApiVersionPrefix}/rates',
      {
        'from': AppDateUtils.toIsoDateString(fromDay),
        'to': AppDateUtils.toIsoDateString(toDay),
        'base': normalizedBase,
        'quotes': normalizedQuote,
      },
    );

    final response = await _get(uri);
    if (response.statusCode == 404) {
      return null;
    }
    _throwIfNonSuccess(response);

    final decoded = _decodeJson(response);
    if (decoded is! List<Object?>) {
      throw AppException(
        ApiFailure(
          statusCode: response.statusCode,
          technicalDetail: 'Expected JSON array from /v2/rates.',
        ),
      );
    }

    ExchangeRateModel? latest;
    for (final entry in decoded) {
      final item = _parseRateObject(
        entry,
        statusCode: response.statusCode,
        expectedBase: normalizedBase,
        expectedQuote: normalizedQuote,
      );
      if (item.observationDate.isAfter(toDay)) {
        continue;
      }
      if (latest == null ||
          item.observationDate.isAfter(latest.observationDate)) {
        latest = item;
      }
    }

    return latest;
  }

  @override
  Future<List<CurrencyInfoModel>> getSupportedCurrencies() async {
    final uri = Uri.https(
      AppConstants.frankfurterHost,
      '${AppConstants.frankfurterApiVersionPrefix}/currencies',
    );

    final response = await _get(uri);
    _throwIfNonSuccess(response);

    final decoded = _decodeJson(response);
    if (decoded is! List<Object?>) {
      throw AppException(
        ApiFailure(
          statusCode: response.statusCode,
          technicalDetail: 'Expected JSON array from /v2/currencies.',
        ),
      );
    }

    final currencies = <CurrencyInfoModel>[];
    for (final entry in decoded) {
      if (entry is! Map<String, Object?>) {
        throw AppException(
          ApiFailure(
            statusCode: response.statusCode,
            technicalDetail: 'Invalid currency entry in /v2/currencies.',
          ),
        );
      }

      final typeRaw = entry['type'];
      if (typeRaw != null && typeRaw != 'currency') {
        continue;
      }

      final codeRaw = entry['iso_code'] ?? entry['code'];
      final nameRaw = entry['name'];
      if (codeRaw is! String ||
          codeRaw.trim().isEmpty ||
          nameRaw is! String ||
          nameRaw.trim().isEmpty) {
        throw AppException(
          ApiFailure(
            statusCode: response.statusCode,
            technicalDetail: 'Currency entry missing iso_code or name.',
          ),
        );
      }

      final code = codeRaw.trim().toUpperCase();
      final name = nameRaw.trim();
      final registryMeta = CurrencyMetadataRegistry.findByCode(code);
      final apiSymbolRaw = entry['symbol'];
      final apiSymbol = apiSymbolRaw is String ? apiSymbolRaw.trim() : '';
      final symbol = registryMeta?.symbol ??
          (apiSymbol.isNotEmpty ? apiSymbol : code);

      currencies.add(
        CurrencyInfoModel(
          code: code,
          name: name,
          symbol: symbol,
          fractionDigits: CurrencyMetadataRegistry.fractionDigitsFor(code),
        ),
      );
    }

    if (currencies.isEmpty) {
      throw AppException(
        ApiFailure(
          statusCode: response.statusCode,
          technicalDetail: 'No fiat currencies found in /v2/currencies.',
        ),
      );
    }

    return List.unmodifiable(currencies);
  }

  Future<http.Response> _get(Uri uri) async {
    try {
      return await _client.get(uri).timeout(_timeout);
    } on AppException {
      rethrow;
    } on TimeoutException catch (error) {
      throw AppException(TimeoutFailure(technicalDetail: error.toString()));
    } on SocketException catch (error) {
      throw AppException(NetworkFailure(technicalDetail: error.toString()));
    } on IOException catch (error) {
      throw AppException(NetworkFailure(technicalDetail: error.toString()));
    } on http.ClientException catch (error) {
      throw AppException(NetworkFailure(technicalDetail: error.toString()));
    }
  }

  void _throwIfNonSuccess(http.Response response) {
    if (response.statusCode == 200) return;

    if (response.statusCode == 404) {
      throw const AppException(
        RateUnavailableFailure(technicalDetail: 'HTTP 404'),
      );
    }

    throw AppException(
      ApiFailure(
        statusCode: response.statusCode,
        technicalDetail: 'HTTP ${response.statusCode}',
      ),
    );
  }

  Object? _decodeJson(http.Response response) {
    final body = utf8.decode(response.bodyBytes);
    if (body.trim().isEmpty) {
      throw AppException(
        ApiFailure(
          statusCode: response.statusCode,
          technicalDetail: 'Empty response body.',
        ),
      );
    }

    try {
      return jsonDecode(body);
    } on FormatException catch (error) {
      throw AppException(
        ApiFailure(
          statusCode: response.statusCode,
          technicalDetail: 'Malformed JSON: ${error.message}',
        ),
      );
    }
  }

  ExchangeRateModel _parseRateObject(
    Object? raw, {
    required int statusCode,
    required String expectedBase,
    required String expectedQuote,
  }) {
    if (raw is! Map<String, Object?>) {
      throw AppException(
        ApiFailure(
          statusCode: statusCode,
          technicalDetail: 'Expected JSON object for exchange rate.',
        ),
      );
    }

    final dateRaw = raw['date'];
    final baseRaw = raw['base'];
    final quoteRaw = raw['quote'];
    final rateRaw = raw['rate'];

    if (dateRaw is! String || baseRaw is! String || quoteRaw is! String) {
      throw AppException(
        ApiFailure(
          statusCode: statusCode,
          technicalDetail: 'Rate object missing required string fields.',
        ),
      );
    }

    final parsedBase = baseRaw.trim().toUpperCase();
    final parsedQuote = quoteRaw.trim().toUpperCase();
    if (parsedBase != expectedBase || parsedQuote != expectedQuote) {
      throw AppException(
        ApiFailure(
          statusCode: statusCode,
          technicalDetail:
              'Unexpected currency pair $parsedBase/$parsedQuote '
              '(expected $expectedBase/$expectedQuote).',
        ),
      );
    }

    final observationDate =
        _parseIsoCalendarDate(dateRaw, statusCode: statusCode);
    final rateText =
        _parsePositiveDecimalRate(rateRaw, statusCode: statusCode);

    return ExchangeRateModel(
      fromCurrency: parsedBase,
      toCurrency: parsedQuote,
      rate: rateText,
      observationDate: observationDate,
      fetchedAt: _nowProvider().toUtc(),
      provider: AppConstants.frankfurterProviderName,
    );
  }

  DateTime _parseIsoCalendarDate(
    String rawDate, {
    required int statusCode,
  }) {
    final trimmed = rawDate.trim();
    try {
      final parsed = AppDateUtils.parseIsoDate(trimmed);
      if (AppDateUtils.toIsoDateString(parsed) != trimmed) {
        throw FormatException('Non-canonical date: $trimmed');
      }
      return parsed;
    } on FormatException catch (error) {
      throw AppException(
        ApiFailure(
          statusCode: statusCode,
          technicalDetail:
              'Invalid observation date "$rawDate": ${error.message}',
        ),
      );
    }
  }

  String _parsePositiveDecimalRate(
    Object? rawRate, {
    required int statusCode,
  }) {
    if (rawRate == null || rawRate is bool) {
      throw AppException(
        ApiFailure(
          statusCode: statusCode,
          technicalDetail: 'Missing or invalid rate value.',
        ),
      );
    }

    if (rawRate is num && !rawRate.isFinite) {
      throw AppException(
        ApiFailure(
          statusCode: statusCode,
          technicalDetail: 'Non-finite rate value: $rawRate',
        ),
      );
    }

    final decimal = Decimal.tryParse(rawRate.toString().trim());
    if (decimal == null || decimal <= Decimal.zero) {
      throw AppException(
        ApiFailure(
          statusCode: statusCode,
          technicalDetail: 'Rate must be greater than zero: $rawRate',
        ),
      );
    }

    return decimal.toString();
  }

  String _normalizeCurrencyCode(
    String code, {
    required String paramName,
  }) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty ||
        normalized.contains('/') ||
        normalized.contains('?')) {
      throw AppException(
        ValidationFailure(
          userMessage: 'Please select a valid currency code.',
          technicalDetail: 'Invalid $paramName currency code: "$code"',
        ),
      );
    }
    return normalized;
  }
}
