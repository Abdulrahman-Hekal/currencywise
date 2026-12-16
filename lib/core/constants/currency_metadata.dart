/// Metadata for an ISO 4217 currency supported by CurrencyWise.
class CurrencyMetadata {
  const CurrencyMetadata({
    required this.code,
    required this.name,
    required this.symbol,
    required this.fractionDigits,
  });

  final String code;
  final String name;
  final String symbol;
  final int fractionDigits;
}

/// Built-in currency precision map and offline fallback currency list (ONB-04, CONV-07).
abstract final class CurrencyMetadataRegistry {
  static const List<CurrencyMetadata> fallbackCurrencies = [
    CurrencyMetadata(
      code: 'EGP',
      name: 'Egyptian Pound',
      symbol: 'EGP',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'USD',
      name: 'US Dollar',
      symbol: r'$',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'EUR',
      name: 'Euro',
      symbol: '€',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'GBP',
      name: 'British Pound',
      symbol: '£',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'SAR',
      name: 'Saudi Riyal',
      symbol: 'SAR',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'AED',
      name: 'UAE Dirham',
      symbol: 'AED',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'KWD',
      name: 'Kuwaiti Dinar',
      symbol: 'KWD',
      fractionDigits: 3,
    ),
    CurrencyMetadata(
      code: 'JOD',
      name: 'Jordanian Dinar',
      symbol: 'JOD',
      fractionDigits: 3,
    ),
    CurrencyMetadata(
      code: 'BHD',
      name: 'Bahraini Dinar',
      symbol: 'BHD',
      fractionDigits: 3,
    ),
    CurrencyMetadata(
      code: 'OMR',
      name: 'Omani Rial',
      symbol: 'OMR',
      fractionDigits: 3,
    ),
    CurrencyMetadata(
      code: 'JPY',
      name: 'Japanese Yen',
      symbol: '¥',
      fractionDigits: 0,
    ),
    CurrencyMetadata(
      code: 'KRW',
      name: 'South Korean Won',
      symbol: '₩',
      fractionDigits: 0,
    ),
    CurrencyMetadata(
      code: 'CAD',
      name: 'Canadian Dollar',
      symbol: r'CA$',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'AUD',
      name: 'Australian Dollar',
      symbol: r'A$',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'CHF',
      name: 'Swiss Franc',
      symbol: 'CHF',
      fractionDigits: 2,
    ),
    CurrencyMetadata(
      code: 'TRY',
      name: 'Turkish Lira',
      symbol: '₺',
      fractionDigits: 2,
    ),
  ];

  static final Map<String, CurrencyMetadata> _byCode = {
    for (final currency in fallbackCurrencies) currency.code: currency,
  };

  /// Known ISO 4217 currencies with non-2 fraction digits that may be returned
  /// by the Frankfurter API even if omitted from [fallbackCurrencies].
  static const Map<String, int> _extraPrecisionOverrides = {
    'BIF': 0,
    'CLP': 0,
    'DJF': 0,
    'GNF': 0,
    'ISK': 0,
    'KMF': 0,
    'PYG': 0,
    'RWF': 0,
    'UGX': 0,
    'VND': 0,
    'VUV': 0,
    'XAF': 0,
    'XOF': 0,
    'XPF': 0,
    'IQD': 3,
    'LYD': 3,
    'TND': 3,
  };

  /// Returns metadata for [code] (case-insensitive), or `null` if unknown.
  static CurrencyMetadata? findByCode(String code) {
    return _byCode[code.trim().toUpperCase()];
  }

  /// Returns supported decimal fraction digits for [currencyCode], defaulting to 2.
  static int fractionDigitsFor(String currencyCode) {
    final normalized = currencyCode.trim().toUpperCase();
    final known = _byCode[normalized];
    if (known != null) return known.fractionDigits;
    return _extraPrecisionOverrides[normalized] ?? 2;
  }

  /// Returns display symbol if known, or the uppercase currency code.
  static String symbolFor(String currencyCode) {
    final normalized = currencyCode.trim().toUpperCase();
    return _byCode[normalized]?.symbol ?? normalized;
  }
}
