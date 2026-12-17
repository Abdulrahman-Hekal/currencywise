class DatabaseSchema {
  // Database version
  static const int version = 1;

  // Table names
  static const String categoriesTable = 'categories';
  static const String transactionsTable = 'transactions';
  static const String budgetsTable = 'budgets';
  static const String exchangeRatesTable = 'exchange_rates';

  // Categories columns
static const String categoryId = 'id';
static const String categoryName = 'name';
static const String categoryIconKey = 'icon_key';
static const String categoryColorHex = 'color_hex';
static const String categoryIsDefault = 'is_default';
static const String categoryCreatedAt = 'created_at';
// Create Categories table
static const String createCategoriesTable = '''
  CREATE TABLE $categoriesTable (
    $categoryId TEXT PRIMARY KEY,
    $categoryName TEXT NOT NULL,
    $categoryIconKey TEXT NOT NULL,
    $categoryColorHex TEXT NOT NULL,
    $categoryIsDefault INTEGER NOT NULL DEFAULT 1,
    $categoryCreatedAt TEXT NOT NULL
  )
''';
// Transactions columns
static const String transactionId = 'id';
static const String transactionTitle = 'title';
static const String transactionAmountMinor = 'amount_minor';
static const String transactionCurrencyCode = 'currency_code';
static const String transactionFractionDigits = 'fraction_digits';
static const String transactionCategoryId = 'category_id';
static const String transactionNote = 'note';
static const String transactionOccurredOn = 'occurred_on';
static const String transactionBaseCurrencyCode = 'base_currency_code';
static const String transactionBaseAmountMinor = 'base_amount_minor';
static const String transactionBaseFractionDigits = 'base_fraction_digits';
static const String transactionFxRate = 'fx_rate';
static const String transactionFxRateDate = 'fx_rate_date';
static const String transactionFxProvider = 'fx_provider';
static const String transactionConversionStatus = 'conversion_status';
static const String transactionCreatedAt = 'created_at';
static const String transactionUpdatedAt = 'updated_at';
// Create Transactions table
static const String createTransactionsTable = '''
  CREATE TABLE $transactionsTable (
    $transactionId TEXT PRIMARY KEY,
    $transactionTitle TEXT NOT NULL,
    $transactionAmountMinor INTEGER NOT NULL CHECK ($transactionAmountMinor > 0),
    $transactionCurrencyCode TEXT NOT NULL,
    $transactionFractionDigits INTEGER NOT NULL,
    $transactionCategoryId TEXT NOT NULL,
    $transactionNote TEXT,
    $transactionOccurredOn TEXT NOT NULL,
    $transactionBaseCurrencyCode TEXT NOT NULL,
    $transactionBaseAmountMinor INTEGER,
    $transactionBaseFractionDigits INTEGER NOT NULL,
    $transactionFxRate TEXT,
    $transactionFxRateDate TEXT,
    $transactionFxProvider TEXT,
    $transactionConversionStatus TEXT NOT NULL
      CHECK ($transactionConversionStatus IN ('converted', 'pending')),
    $transactionCreatedAt TEXT NOT NULL,
    $transactionUpdatedAt TEXT NOT NULL,

    FOREIGN KEY ($transactionCategoryId)
      REFERENCES $categoriesTable ($categoryId)
  )
''';
// Budgets columns
static const String budgetId = 'id';
static const String budgetMonthKey = 'month_key';
static const String budgetScopeKey = 'scope_key';
static const String budgetCategoryId = 'category_id';
static const String budgetAmountMinor = 'amount_minor';
static const String budgetCurrencyCode = 'currency_code';
static const String budgetCreatedAt = 'created_at';
static const String budgetUpdatedAt = 'updated_at';
// Create Budgets table
static const String createBudgetsTable = '''
  CREATE TABLE $budgetsTable (
    $budgetId TEXT PRIMARY KEY,
    $budgetMonthKey TEXT NOT NULL,
    $budgetScopeKey TEXT NOT NULL,
    $budgetCategoryId TEXT,
    $budgetAmountMinor INTEGER NOT NULL CHECK ($budgetAmountMinor > 0),
    $budgetCurrencyCode TEXT NOT NULL,
    $budgetCreatedAt TEXT NOT NULL,
    $budgetUpdatedAt TEXT NOT NULL,

    FOREIGN KEY ($budgetCategoryId)
      REFERENCES $categoriesTable ($categoryId)
  )
''';
// Exchange Rates columns
static const String exchangeRateId = 'id';
static const String exchangeRateBaseCode = 'base_code';
static const String exchangeRateQuoteCode = 'quote_code';
static const String exchangeRateRate = 'rate';
static const String exchangeRateObservationDate = 'observation_date';
static const String exchangeRateFetchedAt = 'fetched_at';
static const String exchangeRateProvider = 'provider';
// Create Exchange Rates table
static const String createExchangeRatesTable = '''
  CREATE TABLE $exchangeRatesTable (
    $exchangeRateId INTEGER PRIMARY KEY AUTOINCREMENT,
    $exchangeRateBaseCode TEXT NOT NULL,
    $exchangeRateQuoteCode TEXT NOT NULL,
    $exchangeRateRate TEXT NOT NULL,
    $exchangeRateObservationDate TEXT NOT NULL,
    $exchangeRateFetchedAt TEXT NOT NULL,
    $exchangeRateProvider TEXT NOT NULL
  )
''';
// Indexes
static const String createTransactionsDateIndex = '''
  CREATE INDEX idx_transactions_occurred_on
  ON $transactionsTable ($transactionOccurredOn)
''';

static const String createTransactionsCategoryIndex = '''
  CREATE INDEX idx_transactions_category_id
  ON $transactionsTable ($transactionCategoryId)
''';

static const String createTransactionsCurrencyIndex = '''
  CREATE INDEX idx_transactions_currency_code
  ON $transactionsTable ($transactionCurrencyCode)
''';

static const String createBudgetsUniqueIndex = '''
  CREATE UNIQUE INDEX idx_budgets_month_scope
  ON $budgetsTable ($budgetMonthKey, $budgetScopeKey)
''';

static const String createExchangeRatesUniqueIndex = '''
  CREATE UNIQUE INDEX idx_exchange_rates_pair_date
  ON $exchangeRatesTable (
    $exchangeRateBaseCode,
    $exchangeRateQuoteCode,
    $exchangeRateObservationDate
  )
''';

static const String createExchangeRatesLookupIndex = '''
  CREATE INDEX idx_exchange_rates_lookup
  ON $exchangeRatesTable (
    $exchangeRateBaseCode,
    $exchangeRateQuoteCode,
    $exchangeRateObservationDate
  )
''';


}