import 'package:equatable/equatable.dart';

import '../../core/utils/date_utils.dart';

/// Conversion state stored in SQLite `transactions.conversion_status`.
enum ConversionStatus {
  converted,
  pending;

  static ConversionStatus fromDb(String value) {
    return switch (value) {
      'converted' => ConversionStatus.converted,
      'pending' => ConversionStatus.pending,
      _ => throw ArgumentError.value(value, 'conversion_status'),
    };
  }
}

/// Expense transaction persisted in the SQLite `transactions` table.
///
/// Rate direction rule (PRD Section 10.2):
/// [fxRate] represents the number of [baseCurrencyCode] units per 1 unit of
/// [currencyCode].
class TransactionModel extends Equatable {
  const TransactionModel({
    required this.id,
    required this.title,
    required this.amountMinor,
    required this.currencyCode,
    required this.fractionDigits,
    required this.categoryId,
    this.note,
    required this.occurredOn,
    required this.baseCurrencyCode,
    this.baseAmountMinor,
    required this.baseFractionDigits,
    this.fxRate,
    this.fxRateDate,
    this.fxProvider,
    required this.conversionStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final int amountMinor;
  final String currencyCode;
  final int fractionDigits;
  final String categoryId;
  final String? note;
  final DateTime occurredOn;
  final String baseCurrencyCode;
  final int? baseAmountMinor;
  final int baseFractionDigits;
  final String? fxRate;
  final DateTime? fxRateDate;
  final String? fxProvider;
  final ConversionStatus conversionStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isConverted =>
      conversionStatus == ConversionStatus.converted && baseAmountMinor != null;

  bool get isPending => conversionStatus == ConversionStatus.pending;

  bool get isSameCurrency =>
      currencyCode.toUpperCase() == baseCurrencyCode.toUpperCase();

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    final fxRateDateRaw = map['fx_rate_date'] as String?;
    return TransactionModel(
      id: map['id']! as String,
      title: map['title']! as String,
      amountMinor: map['amount_minor']! as int,
      currencyCode: map['currency_code']! as String,
      fractionDigits: map['fraction_digits']! as int,
      categoryId: map['category_id']! as String,
      note: map['note'] as String?,
      occurredOn: AppDateUtils.parseIsoDate(map['occurred_on']! as String),
      baseCurrencyCode: map['base_currency_code']! as String,
      baseAmountMinor: map['base_amount_minor'] as int?,
      baseFractionDigits: map['base_fraction_digits']! as int,
      fxRate: map['fx_rate'] as String?,
      fxRateDate: fxRateDateRaw == null
          ? null
          : AppDateUtils.parseIsoDate(fxRateDateRaw),
      fxProvider: map['fx_provider'] as String?,
      conversionStatus:
          ConversionStatus.fromDb(map['conversion_status']! as String),
      createdAt: DateTime.parse(map['created_at']! as String).toUtc(),
      updatedAt: DateTime.parse(map['updated_at']! as String).toUtc(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'amount_minor': amountMinor,
      'currency_code': currencyCode.toUpperCase(),
      'fraction_digits': fractionDigits,
      'category_id': categoryId,
      'note': note,
      'occurred_on': AppDateUtils.toIsoDateString(occurredOn),
      'base_currency_code': baseCurrencyCode.toUpperCase(),
      'base_amount_minor': baseAmountMinor,
      'base_fraction_digits': baseFractionDigits,
      'fx_rate': fxRate,
      'fx_rate_date':
          fxRateDate == null ? null : AppDateUtils.toIsoDateString(fxRateDate!),
      'fx_provider': fxProvider,
      'conversion_status': conversionStatus.name,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  TransactionModel copyWith({
    String? id,
    String? title,
    int? amountMinor,
    String? currencyCode,
    int? fractionDigits,
    String? categoryId,
    String? Function()? note,
    DateTime? occurredOn,
    String? baseCurrencyCode,
    int? Function()? baseAmountMinor,
    int? baseFractionDigits,
    String? Function()? fxRate,
    DateTime? Function()? fxRateDate,
    String? Function()? fxProvider,
    ConversionStatus? conversionStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amountMinor: amountMinor ?? this.amountMinor,
      currencyCode: currencyCode ?? this.currencyCode,
      fractionDigits: fractionDigits ?? this.fractionDigits,
      categoryId: categoryId ?? this.categoryId,
      note: note != null ? note() : this.note,
      occurredOn: occurredOn ?? this.occurredOn,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      baseAmountMinor:
          baseAmountMinor != null ? baseAmountMinor() : this.baseAmountMinor,
      baseFractionDigits: baseFractionDigits ?? this.baseFractionDigits,
      fxRate: fxRate != null ? fxRate() : this.fxRate,
      fxRateDate: fxRateDate != null ? fxRateDate() : this.fxRateDate,
      fxProvider: fxProvider != null ? fxProvider() : this.fxProvider,
      conversionStatus: conversionStatus ?? this.conversionStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        amountMinor,
        currencyCode,
        fractionDigits,
        categoryId,
        note,
        occurredOn,
        baseCurrencyCode,
        baseAmountMinor,
        baseFractionDigits,
        fxRate,
        fxRateDate,
        fxProvider,
        conversionStatus,
        createdAt,
        updatedAt,
      ];
}
