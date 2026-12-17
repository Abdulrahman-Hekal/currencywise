
import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/category_model.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/models/transaction_model.dart';

/// Lifecycle of the add/edit expense form.
enum ExpenseFormStatus {
  initial,
  ready,
  saving,
  saved,
  failure,
}

/// Live base-currency estimate for the amount currently typed in the form.
class ConversionPreview extends Equatable {
  const ConversionPreview({
    required this.baseAmountMinor,
    required this.baseCurrencyCode,
    required this.baseFractionDigits,
    required this.fxRate,
    required this.rateDate,
    this.provider,
  });

  final int baseAmountMinor;
  final String baseCurrencyCode;
  final int baseFractionDigits;
  final String fxRate;
  final DateTime rateDate;
  final String? provider;

  @override
  List<Object?> get props => [
        baseAmountMinor,
        baseCurrencyCode,
        baseFractionDigits,
        fxRate,
        rateDate,
        provider,
      ];
}

/// Immutable state for the add/edit expense form.
class ExpenseFormState extends Equatable {
  const ExpenseFormState({
    this.status = ExpenseFormStatus.initial,
    this.isEditing = false,
    this.title = '',
    this.amountText = '',
    this.note = '',
    this.currencyCode = AppConstants.defaultBaseCurrencyCode,
    this.fractionDigits = 2,
    this.categoryId,
    required this.occurredOn,
    this.baseCurrencyCode = AppConstants.defaultBaseCurrencyCode,
    this.baseFractionDigits = 2,
    this.categories = const <CategoryModel>[],
    this.currencies = const <CurrencyInfoModel>[],
    this.preview,
    this.isPreviewLoading = false,
    this.previewMessage,
    this.fieldErrors = const <String, String>{},
    this.failure,
    this.isDirty = false,
    this.savedTransaction,
  });

  final ExpenseFormStatus status;
  final bool isEditing;

  final String title;
  final String amountText;
  final String note;

  final String currencyCode;
  final int fractionDigits;

  final String? categoryId;
  final DateTime occurredOn;

  final String baseCurrencyCode;
  final int baseFractionDigits;

  final List<CategoryModel> categories;
  final List<CurrencyInfoModel> currencies;

  /// Estimate for the current amount, currency, and date.
  final ConversionPreview? preview;

  final bool isPreviewLoading;

  /// Explains why a preview is unavailable.
  final String? previewMessage;

  final Map<String, String> fieldErrors;
  final AppFailure? failure;

  final bool isDirty;
  final TransactionModel? savedTransaction;

  bool get isSaving => status == ExpenseFormStatus.saving;

  bool get isReady => status == ExpenseFormStatus.ready;

  bool get isSameAsBaseCurrency =>
      currencyCode.trim().toUpperCase() ==
      baseCurrencyCode.trim().toUpperCase();

  /// Parsed amount in the selected currency's minor units.
  ///
  /// Returns null when the value is empty, invalid, zero, negative, or has
  /// more decimal places than the currency supports.
  int? get amountMinor => MoneyUtils.parsePositiveAmountToMinorUnits(
        amountText,
        fractionDigits: fractionDigits,
      );

  bool get hasRequiredInputs {
    final trimmedTitle = title.trim();

    return trimmedTitle.length >= AppConstants.minExpenseTitleLength &&
        trimmedTitle.length <= AppConstants.maxExpenseTitleLength &&
        amountMinor != null &&
        categoryId != null &&
        note.trim().length <= AppConstants.maxExpenseNoteLength;
  }

  /// Whether the form currently has enough valid input to be saved.
  bool get canSave => hasRequiredInputs && !isSaving;

  CategoryModel? get selectedCategory {
    for (final category in categories) {
      if (category.id == categoryId) return category;
    }

    return null;
  }

  String? get titleError => fieldErrors['title'];

  String? get amountError => fieldErrors['amount'];

  String? get categoryError => fieldErrors['category'];

  String? get noteError => fieldErrors['note'];

  ExpenseFormState copyWith({
    ExpenseFormStatus? status,
    bool? isEditing,
    String? title,
    String? amountText,
    String? note,
    String? currencyCode,
    int? fractionDigits,
    String? Function()? categoryId,
    DateTime? occurredOn,
    String? baseCurrencyCode,
    int? baseFractionDigits,
    List<CategoryModel>? categories,
    List<CurrencyInfoModel>? currencies,
    ConversionPreview? Function()? preview,
    bool? isPreviewLoading,
    String? Function()? previewMessage,
    Map<String, String>? fieldErrors,
    AppFailure? Function()? failure,
    bool? isDirty,
    TransactionModel? Function()? savedTransaction,
  }) {
    return ExpenseFormState(
      status: status ?? this.status,
      isEditing: isEditing ?? this.isEditing,
      title: title ?? this.title,
      amountText: amountText ?? this.amountText,
      note: note ?? this.note,
      currencyCode: currencyCode ?? this.currencyCode,
      fractionDigits: fractionDigits ?? this.fractionDigits,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      occurredOn: occurredOn ?? this.occurredOn,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      baseFractionDigits: baseFractionDigits ?? this.baseFractionDigits,
      categories: categories ?? this.categories,
      currencies: currencies ?? this.currencies,
      preview: preview != null ? preview() : this.preview,
      isPreviewLoading: isPreviewLoading ?? this.isPreviewLoading,
      previewMessage:
          previewMessage != null ? previewMessage() : this.previewMessage,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      failure: failure != null ? failure() : this.failure,
      isDirty: isDirty ?? this.isDirty,
      savedTransaction: savedTransaction != null
          ? savedTransaction()
          : this.savedTransaction,
    );
  }

  @override
  List<Object?> get props => [
        status,
        isEditing,
        title,
        amountText,
        note,
        currencyCode,
        fractionDigits,
        categoryId,
        occurredOn,
        baseCurrencyCode,
        baseFractionDigits,
        categories,
        currencies,
        preview,
        isPreviewLoading,
        previewMessage,
        fieldErrors,
        failure,
        isDirty,
        savedTransaction,
      ];
}
