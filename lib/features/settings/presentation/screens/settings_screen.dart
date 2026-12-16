import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../shared/models/app_settings_model.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

/// Settings screen for theme mode, base currency status (SET-05), CSV export
/// (SET-04), local data reset (SET-03), and provider attribution (SET-02).
///
/// Owned by Member 2 (UI/UX). Keep [SettingsCubit] integration intact.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocConsumer<SettingsCubit, SettingsState>(
        listener: (context, state) {
          if (state.status == SettingsStatus.failure && state.failure != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.failure!.userMessage)),
            );
          } else if (state.infoMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.infoMessage!)),
            );
          }
        },
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                title: const Text('Base currency'),
                subtitle: Text(
                  state.canChangeBaseCurrency
                      ? '${state.settings.baseCurrencyCode} (editable while no expenses exist)'
                      : '${state.settings.baseCurrencyCode} (locked while expenses exist)',
                ),
              ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('Theme'),
              ),
              SegmentedButton<AppThemePreference>(
                segments: const [
                  ButtonSegment(
                    value: AppThemePreference.system,
                    label: Text('System'),
                  ),
                  ButtonSegment(
                    value: AppThemePreference.light,
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: AppThemePreference.dark,
                    label: Text('Dark'),
                  ),
                ],
                selected: {state.settings.themePreference},
                onSelectionChanged: (selection) {
                  context.read<SettingsCubit>().changeTheme(selection.first);
                },
              ),
              const SizedBox(height: 24),
              const ListTile(
                title: Text('Version'),
                subtitle: Text(AppConstants.appVersion),
              ),
              const ListTile(
                title: Text('Exchange-rate source'),
                subtitle: Text(AppConstants.exchangeRateAttribution),
              ),
            ],
          );
        },
      ),
    );
  }
}
