import 'package:currencywise/app/app.dart';
import 'package:currencywise/app/app_dependencies.dart';
import 'package:currencywise/app/theme/app_theme.dart';
import 'package:currencywise/core/constants/app_constants.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:currencywise/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:currencywise/features/settings/presentation/screens/settings_screen.dart';
import 'package:currencywise/shared/models/app_settings_model.dart';
import 'package:currencywise/shared/models/budget_model.dart';
import 'package:currencywise/shared/models/category_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:currencywise/shared/repositories/csv_export_service.dart';
import 'package:currencywise/shared/widgets/budget_progress_card.dart';
import 'package:currencywise/shared/widgets/category_icon_badge.dart';
import 'package:currencywise/shared/widgets/confirmation_dialog.dart';
import 'package:currencywise/shared/widgets/empty_state_view.dart';
import 'package:currencywise/shared/widgets/error_state_view.dart';
import 'package:currencywise/shared/widgets/loading_view.dart';
import 'package:currencywise/shared/widgets/searchable_currency_sheet.dart';
import 'package:currencywise/shared/widgets/transaction_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingCsvExportService implements CsvExportService {
  int exportCalls = 0;
  int shareCalls = 0;
  String? lastSharedPath;

  @override
  Future<String> exportTransactionsToCsvFile({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
  }) async {
    exportCalls++;
    return '/tmp/currencywise_export.csv';
  }

  @override
  Future<void> shareCsvFile(String filePath) async {
    shareCalls++;
    lastSharedPath = filePath;
  }
}

TransactionModel _sampleTransaction({
  String id = 'tx-1',
  String title = 'Cloud Hosting',
  int amountMinor = 1000,
  String currencyCode = 'USD',
  int? baseAmountMinor = 50500,
  String baseCurrencyCode = 'EGP',
  String? fxRate = '50.50',
  DateTime? fxRateDate,
  ConversionStatus conversionStatus = ConversionStatus.converted,
  DateTime? occurredOn,
}) {
  final date = occurredOn ?? DateTime(2026, 12, 10);
  return TransactionModel(
    id: id,
    title: title,
    amountMinor: amountMinor,
    currencyCode: currencyCode,
    fractionDigits: 2,
    categoryId: CategoryConstants.billsUtilitiesId,
    occurredOn: date,
    baseCurrencyCode: baseCurrencyCode,
    baseAmountMinor: baseAmountMinor,
    baseFractionDigits: 2,
    fxRate: fxRate,
    fxRateDate: fxRateDate ?? (conversionStatus == ConversionStatus.converted ? date : null),
    fxProvider:
        conversionStatus == ConversionStatus.converted ? 'Frankfurter' : null,
    conversionStatus: conversionStatus,
    createdAt: DateTime.utc(2026, 12, 10),
    updatedAt: DateTime.utc(2026, 12, 10),
  );
}

void main() {
  group('SplashScreen & OnboardingScreen', () {
    testWidgets('SplashScreen renders app title, tagline, and progress',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const SplashScreen(),
        ),
      );

      expect(find.text(AppConstants.appName), findsOneWidget);
      expect(find.text(AppConstants.appTagline), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets(
      'Onboarding lets user search and select a custom base currency (USD)',
      (tester) async {
        final dependencies = await AppDependencies.create();
        addTearDown(dependencies.dispose);

        await tester.pumpWidget(CurrencyWiseApp(dependencies: dependencies));
        await tester.pumpAndSettle();

        expect(find.text('Welcome to CurrencyWise'), findsOneWidget);
        expect(find.text('Egyptian Pound'), findsOneWidget);
        expect(find.text('Suggested'), findsOneWidget);

        final selector = find.byKey(const Key('onboarding_currency_selector'));
        await tester.ensureVisible(selector);
        await tester.pumpAndSettle();
        await tester.tap(selector);
        await tester.pumpAndSettle();

        expect(find.text('Choose base currency'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'USD');
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(SearchableCurrencySheet),
            matching: find.text('US Dollar'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(SearchableCurrencySheet),
            matching: find.text('Egyptian Pound'),
          ),
          findsNothing,
        );

        await tester.tap(find.text('US Dollar'));
        await tester.pumpAndSettle();

        expect(find.text('US Dollar'), findsOneWidget);

        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        expect(find.byType(NavigationBar), findsOneWidget);
        expect(
          await dependencies.preferencesRepository.getBaseCurrencyCode(),
          'USD',
        );
      },
    );

    testWidgets('Onboarding lays out cleanly on small 320x568 viewport',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dependencies = await AppDependencies.create();
      addTearDown(dependencies.dispose);

      await tester.pumpWidget(CurrencyWiseApp(dependencies: dependencies));
      await tester.pumpAndSettle();

      expect(find.text('Get Started'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('SettingsScreen', () {
    Future<({
      AppDependencies deps,
      SettingsCubit cubit,
      _RecordingCsvExportService csvService,
    })> pumpSettingsScreen(
      WidgetTester tester, {
      int initialTransactions = 0,
    }) async {
      final csvService = _RecordingCsvExportService();
      final deps = await AppDependencies.create(csvExportService: csvService);
      await deps.preferencesRepository.completeOnboarding(
        baseCurrencyCode: 'EGP',
      );
      for (var i = 0; i < initialTransactions; i++) {
        await deps.transactionRepository.saveTransaction(
          _sampleTransaction(id: 'tx-$i'),
        );
      }

      final cubit = SettingsCubit(
        preferencesRepository: deps.preferencesRepository,
        transactionRepository: deps.transactionRepository,
        categoryRepository: deps.categoryRepository,
        budgetRepository: deps.budgetRepository,
        exchangeRateRepository: deps.exchangeRateRepository,
        csvExportService: deps.csvExportService,
        refreshBus: deps.refreshBus,
      );
      await cubit.loadSettings();

      await tester.pumpWidget(
        RepositoryProvider<AppDependencies>.value(
          value: deps,
          child: BlocProvider<SettingsCubit>.value(
            value: cubit,
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              home: const SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      return (deps: deps, cubit: cubit, csvService: csvService);
    }

    testWidgets(
      'changes theme, allows base currency update when empty, and displays attribution',
      (tester) async {
        final ctx = await pumpSettingsScreen(tester);
        addTearDown(() async {
          await ctx.cubit.close();
          await ctx.deps.dispose();
        });

        expect(find.text('EGP — Egyptian Pound'), findsOneWidget);

        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(
          ctx.cubit.state.settings.themePreference,
          AppThemePreference.dark,
        );

        await tester.tap(find.text('Base currency'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'EUR');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Euro'));
        await tester.pumpAndSettle();

        expect(ctx.cubit.state.settings.baseCurrencyCode, 'EUR');
        expect(find.text('EUR — Euro'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('${AppConstants.appName} v${AppConstants.appVersion}'),
          200,
        );
        expect(
          find.text('${AppConstants.appName} v${AppConstants.appVersion}'),
          findsOneWidget,
        );
        expect(find.text(AppConstants.exchangeRateAttribution), findsOneWidget);
      },
    );

    testWidgets('locks base currency when transactions exist (SET-05)',
        (tester) async {
      final ctx = await pumpSettingsScreen(tester, initialTransactions: 2);
      addTearDown(() async {
        await ctx.cubit.close();
        await ctx.deps.dispose();
      });

      expect(find.text('Locked'), findsOneWidget);
      expect(
        find.textContaining('Base currency cannot be changed while 2 expenses exist'),
        findsOneWidget,
      );

      await tester.tap(find.text('Base currency'));
      await tester.pumpAndSettle();

      expect(find.text('Change base currency'), findsNothing);
    });

    testWidgets('shows privacy notice before CSV export (SET-04 / PRD 12)',
        (tester) async {
      final ctx = await pumpSettingsScreen(tester, initialTransactions: 1);
      addTearDown(() async {
        await ctx.cubit.close();
        await ctx.deps.dispose();
      });

      await tester.scrollUntilVisible(
        find.text('Export expenses (CSV)'),
        200,
      );
      await tester.tap(find.text('Export expenses (CSV)'));
      await tester.pumpAndSettle();

      expect(find.text('Export expenses to CSV?'), findsOneWidget);
      expect(
        find.textContaining('personal financial information'),
        findsOneWidget,
      );

      await tester.tap(find.text('Export CSV'));
      await tester.pumpAndSettle();

      expect(ctx.csvService.exportCalls, 1);
      expect(ctx.csvService.shareCalls, 1);
    });

    testWidgets('confirms before deleting all local data (SET-03)',
        (tester) async {
      final ctx = await pumpSettingsScreen(tester, initialTransactions: 1);
      addTearDown(() async {
        await ctx.cubit.close();
        await ctx.deps.dispose();
      });

      await tester.scrollUntilVisible(
        find.text('Delete all local data'),
        200,
      );
      await tester.tap(find.text('Delete all local data'));
      await tester.pumpAndSettle();

      expect(find.text('Delete all local data?'), findsOneWidget);
      await tester.tap(find.text('Delete All Data'));
      await tester.pumpAndSettle();

      expect(await ctx.deps.transactionRepository.getTransactionCount(), 0);
      expect(
        await ctx.deps.preferencesRepository.isOnboardingCompleted(),
        isFalse,
      );
    });
  });

  group('Shared UI Widgets', () {
    testWidgets('CategoryIconBadge maps all 9 seeded categories',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Wrap(
              children: [
                for (final spec in CategoryConstants.seedCategories)
                  CategoryIconBadge(
                    iconKey: spec.iconKey,
                    colorHex: spec.colorHex,
                    semanticLabel: spec.name,
                  ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.byType(CategoryIconBadge),
        findsNWidgets(CategoryConstants.seedCategories.length),
      );
    });

    testWidgets('TransactionCard renders converted and pending transactions',
        (tester) async {
      final category = CategoryModel(
        id: CategoryConstants.billsUtilitiesId,
        name: 'Bills & Utilities',
        iconKey: 'receipt_long',
        colorHex: '#0D9488',
        isDefault: true,
        createdAt: DateTime.utc(2026, 1, 1),
      );

      final converted = _sampleTransaction();
      final pending = _sampleTransaction(
        id: 'tx-2',
        title: 'Hotel Booking',
        baseAmountMinor: null,
        fxRate: null,
        conversionStatus: ConversionStatus.pending,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ListView(
              children: [
                TransactionCard(transaction: converted, category: category),
                TransactionCard(transaction: pending, category: category),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Cloud Hosting'), findsOneWidget);
      expect(find.text('USD 10.00'), findsNWidgets(2));
      expect(find.text('≈ EGP 505.00'), findsOneWidget);
      expect(find.text('Rate date: 2026-12-10'), findsOneWidget);
      expect(find.text('Hotel Booking'), findsOneWidget);
      expect(find.text('Conversion pending'), findsOneWidget);
    });

    testWidgets(
      'BudgetProgressCard renders normal, exceeded, and pending warning states',
      (tester) async {
        final now = DateTime.utc(2026, 12, 1);
        final budget = BudgetModel(
          id: 'b-1',
          monthKey: '2026-12',
          scopeKey: BudgetModel.overallScopeKey,
          amountMinor: 100000,
          currencyCode: 'EGP',
          createdAt: now,
          updatedAt: now,
        );

        final normalProgress = BudgetProgressModel(
          budget: budget,
          spentMinor: 40000,
          remainingMinor: 60000,
          overBudgetMinor: 0,
          percentageUsed: 40.0,
          pendingExpenseCount: 0,
        );

        final exceededWithPending = BudgetProgressModel(
          budget: budget,
          spentMinor: 120000,
          remainingMinor: 0,
          overBudgetMinor: 20000,
          percentageUsed: 120.0,
          pendingExpenseCount: 2,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ListView(
                children: [
                  BudgetProgressCard(progress: normalProgress),
                  BudgetProgressCard(progress: exceededWithPending),
                ],
              ),
            ),
          ),
        );

        expect(find.text('On track'), findsOneWidget);
        expect(find.text('40% used'), findsOneWidget);
        expect(find.text('EGP 600.00 left'), findsOneWidget);

        expect(find.text('Over budget'), findsOneWidget);
        expect(find.text('120% used'), findsOneWidget);
        expect(find.text('Over by EGP 200.00'), findsOneWidget);
        expect(
          find.text('Totals exclude 2 expenses awaiting conversion.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'EmptyStateView, ErrorStateView, and ConfirmationDialog work',
      (tester) async {
        var retried = false;
        bool? dialogResult;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (context) => SingleChildScrollView(
                  child: Column(
                    children: [
                      const EmptyStateView(
                        icon: Icons.inbox_outlined,
                        title: 'No expenses yet',
                        message: 'Add your first expense.',
                      ),
                      ErrorStateView(
                        message: 'Unable to load data.',
                        onRetry: () => retried = true,
                      ),
                      FilledButton(
                        onPressed: () async {
                          dialogResult = await ConfirmationDialog.show(
                            context,
                            title: 'Confirm action',
                            message: 'Proceed?',
                            isDestructive: true,
                          );
                        },
                        child: const Text('Open Dialog'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('No expenses yet'), findsOneWidget);

        await tester.tap(find.text('Try Again'));
        await tester.pump();
        expect(retried, isTrue);

        await tester.ensureVisible(find.text('Open Dialog'));
        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();

        expect(find.text('Confirm action'), findsOneWidget);
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(dialogResult, isTrue);
      },
    );

    testWidgets('LoadingView renders progress indicator and message',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: LoadingView(message: 'Loading...'),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading...'), findsOneWidget);
    });
  });
}
