import 'package:equatable/equatable.dart';

/// Application-level failure types used by repositories and Cubits so raw
/// technical exceptions are never exposed directly to end users.
sealed class AppFailure extends Equatable {
  const AppFailure({
    required this.userMessage,
    this.technicalDetail,
  });

  final String userMessage;
  final String? technicalDetail;

  @override
  List<Object?> get props => [userMessage, technicalDetail];
}

class NetworkFailure extends AppFailure {
  const NetworkFailure({
    super.userMessage =
        'No internet connection. Please check your connection and try again.',
    super.technicalDetail,
  });
}

class TimeoutFailure extends AppFailure {
  const TimeoutFailure({
    super.userMessage =
        'The exchange-rate service took too long to respond. Please try again.',
    super.technicalDetail,
  });
}

class ApiFailure extends AppFailure {
  const ApiFailure({
    super.userMessage =
        'Unable to retrieve exchange rates right now. Please try again later.',
    this.statusCode,
    super.technicalDetail,
  });

  final int? statusCode;

  @override
  List<Object?> get props => [userMessage, statusCode, technicalDetail];
}

class RateUnavailableFailure extends AppFailure {
  const RateUnavailableFailure({
    super.userMessage =
        'No exchange rate is available for this currency pair and date.',
    super.technicalDetail,
  });
}

class DatabaseFailure extends AppFailure {
  const DatabaseFailure({
    super.userMessage = 'Could not save or read local data. Please try again.',
    super.technicalDetail,
  });
}

class ValidationFailure extends AppFailure {
  const ValidationFailure({
    required super.userMessage,
    super.technicalDetail,
  });
}

class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure({
    super.userMessage = 'Something went wrong. Please try again.',
    super.technicalDetail,
  });
}

/// Exception wrapping a typed [AppFailure] for repository/data-source boundaries.
class AppException implements Exception {
  const AppException(this.failure);

  final AppFailure failure;

  @override
  String toString() => 'AppException(${failure.userMessage})';
}

/// Translates arbitrary thrown objects into safe, user-facing [AppFailure]s.
abstract final class ErrorMapper {
  static AppFailure toFailure(Object error) {
    if (error is AppException) {
      return error.failure;
    }
    if (error is AppFailure) {
      return error;
    }
    return UnexpectedFailure(technicalDetail: error.toString());
  }
}
