import 'dart:convert';
import 'dart:io';

import 'package:currencywise/core/constants/app_constants.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/data/remote/frankfurter_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _readFixture(String fileName) {
  return File('test/fixtures/$fileName').readAsStringSync();
}

void main() {
  final fixedNow = DateTime.utc(2026, 12, 17, 12, 0);

  group('FrankfurterApiService', () {
    test('getLatestRate parses 200 response and sends only currency codes', () async {
      late Uri capturedUri;
      late String capturedMethod;
      late String capturedBody;

      final client = MockClient((request) async {
        capturedUri = request.url;
        capturedMethod = request.method;
        capturedBody = request.body;
        return http.Response(
          _readFixture('frankfurter_latest_usd_egp.json'),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = FrankfurterApiService(
        client: client,
        nowProvider: () => fixedNow,
      );

      final result = await service.getLatestRate(base: ' usd ', quote: 'egp');

      expect(capturedMethod, 'GET');
      expect(capturedBody, isEmpty);
      expect(capturedUri.scheme, 'https');
      expect(capturedUri.host, AppConstants.frankfurterHost);
      expect(capturedUri.path, '/v2/rate/USD/EGP');
      expect(capturedUri.queryParameters, isEmpty);

      expect(result.fromCurrency, 'USD');
      expect(result.toCurrency, 'EGP');
      expect(result.rate, '54.188');
      expect(result.observationDate, DateTime(2026, 12, 17));
      expect(result.fetchedAt, fixedNow);
      expect(result.provider, AppConstants.frankfurterProviderName);
    });

    test('getRateForDate parses historical response with exact date query', () async {
      late Uri capturedUri;

      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          _readFixture('frankfurter_historical_usd_egp.json'),
          200,
        );
      });

      final service = FrankfurterApiService(
        client: client,
        nowProvider: () => fixedNow,
      );

      final result = await service.getRateForDate(
        base: 'USD',
        quote: 'EGP',
        date: DateTime(2026, 12, 1, 18, 30),
      );

      expect(capturedUri.path, '/v2/rate/USD/EGP');
      expect(capturedUri.queryParameters, {'date': '2026-12-01'});
      expect(result.rate, '54.362');
      expect(result.observationDate, DateTime(2026, 12, 1));
    });

    test('getRateForDate rejects observation date after requested date', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'date': '2026-12-05',
            'base': 'USD',
            'quote': 'EGP',
            'rate': 54.1,
          }),
          200,
        );
      });

      final service = FrankfurterApiService(client: client);

      await expectLater(
        () => service.getRateForDate(
          base: 'USD',
          quote: 'EGP',
          date: DateTime(2026, 12, 1),
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.failure,
            'failure',
            isA<RateUnavailableFailure>(),
          ),
        ),
      );
    });

    test('getMostRecentRateInRange selects latest rate on or before toDate', () async {
      late Uri capturedUri;

      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          _readFixture('frankfurter_range_usd_egp.json'),
          200,
        );
      });

      final service = FrankfurterApiService(
        client: client,
        nowProvider: () => fixedNow,
      );

      // Range fixture contains 2026-11-28 .. 2026-12-01; requesting up to 2026-11-30
      // must ignore 2026-12-01 and return 2026-11-30.
      final result = await service.getMostRecentRateInRange(
        base: 'USD',
        quote: 'EGP',
        fromDate: DateTime(2026, 11, 24),
        toDate: DateTime(2026, 11, 30),
      );

      expect(capturedUri.path, '/v2/rates');
      expect(capturedUri.queryParameters, {
        'from': '2026-11-24',
        'to': '2026-11-30',
        'base': 'USD',
        'quotes': 'EGP',
      });
      expect(result, isNotNull);
      expect(result!.observationDate, DateTime(2026, 11, 30));
      expect(result.rate, '54.666');
    });

    test('getMostRecentRateInRange returns null for empty array or 404', () async {
      final emptyClient = MockClient((_) async => http.Response('[]', 200));
      final notFoundClient = MockClient(
        (_) async => http.Response(_readFixture('frankfurter_404.json'), 404),
      );

      final emptyResult = await FrankfurterApiService(
        client: emptyClient,
      ).getMostRecentRateInRange(
        base: 'USD',
        quote: 'EGP',
        fromDate: DateTime(2026, 11, 24),
        toDate: DateTime(2026, 12, 1),
      );

      final notFoundResult = await FrankfurterApiService(
        client: notFoundClient,
      ).getMostRecentRateInRange(
        base: 'USD',
        quote: 'EGP',
        fromDate: DateTime(2026, 11, 24),
        toDate: DateTime(2026, 12, 1),
      );

      expect(emptyResult, isNull);
      expect(notFoundResult, isNull);
    });

    test(
      'getSupportedCurrencies filters non-fiat entries and merges metadata',
      () async {
        final client = MockClient((request) async {
          expect(request.url.path, '/v2/currencies');
          return http.Response(
            _readFixture('frankfurter_currencies.json'),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final service = FrankfurterApiService(client: client);
        final currencies = await service.getSupportedCurrencies();
        final codes = currencies.map((c) => c.code).toList();

        expect(codes, isNot(contains('AAVE')));
        expect(codes, isNot(contains('XAU')));
        expect(codes, containsAll(['AED', 'EGP', 'EUR', 'GBP', 'JPY', 'KWD', 'SAR', 'USD']));

        final egp = currencies.firstWhere((c) => c.code == 'EGP');
        expect(egp.name, 'Egyptian Pound');
        expect(egp.symbol, 'EGP');
        expect(egp.fractionDigits, 2);

        final jpy = currencies.firstWhere((c) => c.code == 'JPY');
        expect(jpy.fractionDigits, 0);
        expect(jpy.symbol, '¥');

        final kwd = currencies.firstWhere((c) => c.code == 'KWD');
        expect(kwd.fractionDigits, 3);
      },
    );

    test('maps HTTP 404 to RateUnavailableFailure', () async {
      final client = MockClient(
        (_) async => http.Response(_readFixture('frankfurter_404.json'), 404),
      );
      final service = FrankfurterApiService(client: client);

      await expectLater(
        () => service.getLatestRate(base: 'USD', quote: 'EGP'),
        throwsA(
          isA<AppException>().having(
            (e) => e.failure,
            'failure',
            isA<RateUnavailableFailure>(),
          ),
        ),
      );
    });

    test('maps HTTP 400, 422, and 500 to ApiFailure with statusCode', () async {
      for (final status in [400, 422, 500]) {
        final body = status == 422
            ? _readFixture('frankfurter_422.json')
            : '{"message":"error"}';
        final client = MockClient((_) async => http.Response(body, status));
        final service = FrankfurterApiService(client: client);

        await expectLater(
          () => service.getLatestRate(base: 'USD', quote: 'ZZZ'),
          throwsA(
            isA<AppException>().having(
              (e) => e.failure,
              'failure',
              isA<ApiFailure>().having((f) => f.statusCode, 'statusCode', status),
            ),
          ),
        );
      }
    });

    test('maps SocketException and ClientException to NetworkFailure', () async {
      final socketClient = MockClient(
        (_) async => throw const SocketException('Network unreachable'),
      );
      final httpClient = MockClient(
        (_) async => throw http.ClientException('Connection closed'),
      );
      final socketService = FrankfurterApiService(client: socketClient);
      final httpService = FrankfurterApiService(client: httpClient);

      await expectLater(
        () => socketService.getLatestRate(base: 'USD', quote: 'EGP'),
        throwsA(
          isA<AppException>().having(
            (e) => e.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        ),
      );

      await expectLater(
        () => httpService.getLatestRate(base: 'USD', quote: 'EGP'),
        throwsA(
          isA<AppException>().having(
            (e) => e.failure,
            'failure',
            isA<NetworkFailure>(),
          ),
        ),
      );
    });

    test('maps TimeoutException to TimeoutFailure', () async {
      final client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response(_readFixture('frankfurter_latest_usd_egp.json'), 200);
      });
      final service = FrankfurterApiService(
        client: client,
        timeout: const Duration(milliseconds: 5),
      );

      await expectLater(
        () => service.getLatestRate(base: 'USD', quote: 'EGP'),
        throwsA(
          isA<AppException>().having(
            (e) => e.failure,
            'failure',
            isA<TimeoutFailure>(),
          ),
        ),
      );
    });

    test('maps malformed JSON, invalid dates, and non-positive rates to ApiFailure', () async {
      final invalidBodies = [
        'not json {',
        '',
        '{"date":"2026-12-17","base":"USD","quote":"EGP"}',
        '{"date":"2026-02-30","base":"USD","quote":"EGP","rate":50.0}',
        '{"date":"2026-12-17","base":"USD","quote":"EGP","rate":0}',
        '{"date":"2026-12-17","base":"USD","quote":"EGP","rate":-5}',
        '{"date":"2026-12-17","base":"EUR","quote":"EGP","rate":50.0}',
      ];

      for (final body in invalidBodies) {
        final client = MockClient((_) async => http.Response(body, 200));
        final service = FrankfurterApiService(client: client);

        await expectLater(
          () => service.getLatestRate(base: 'USD', quote: 'EGP'),
          throwsA(
            isA<AppException>().having(
              (e) => e.failure,
              'failure',
              isA<ApiFailure>(),
            ),
          ),
        );
      }
    });
  });
}
