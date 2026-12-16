import 'package:equatable/equatable.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/app_settings_model.dart';

enum SettingsStatus {
  initial,
  loading,
  loaded,
  actionInProgress,
  exportSuccess,
  dataCleared,
  failure,
}

class SettingsState extends Equatable {
  const SettingsState({
    this.status = SettingsStatus.initial,
    this.settings = const AppSettingsModel.defaults(),
    this.transactionCount = 0,
    this.lastExportedFilePath,
    this.failure,
    this.infoMessage,
  });

  final SettingsStatus status;
  final AppSettingsModel settings;
  final int transactionCount;
  final String? lastExportedFilePath;
  final AppFailure? failure;
  final String? infoMessage;

  bool get canChangeBaseCurrency => transactionCount == 0;

  SettingsState copyWith({
    SettingsStatus? status,
    AppSettingsModel? settings,
    int? transactionCount,
    String? Function()? lastExportedFilePath,
    AppFailure? Function()? failure,
    String? Function()? infoMessage,
  }) {
    return SettingsState(
      status: status ?? this.status,
      settings: settings ?? this.settings,
      transactionCount: transactionCount ?? this.transactionCount,
      lastExportedFilePath: lastExportedFilePath != null
          ? lastExportedFilePath()
          : this.lastExportedFilePath,
      failure: failure != null ? failure() : this.failure,
      infoMessage: infoMessage != null ? infoMessage() : this.infoMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        settings,
        transactionCount,
        lastExportedFilePath,
        failure,
        infoMessage,
      ];
}
