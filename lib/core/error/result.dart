import 'package:thoothu/core/error/error_mapper.dart';
import 'package:thoothu/core/error/failures.dart';

/// A typed outcome used across the data and domain layers.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is FailureResult<T>;

  T? get dataOrNull => switch (this) {
    Success<T>(:final data) => data,
    FailureResult<T>() => null,
  };

  AppFailure? get failureOrNull => switch (this) {
    Success<T>() => null,
    FailureResult<T>(:final failure) => failure,
  };

  R fold<R>({
    required R Function(T data) onSuccess,
    required R Function(AppFailure failure) onFailure,
  }) => switch (this) {
    Success<T>(:final data) => onSuccess(data),
    FailureResult<T>(:final failure) => onFailure(failure),
  };

  Result<R> map<R>(R Function(T data) transform) => switch (this) {
    Success<T>(:final data) => Success(transform(data)),
    FailureResult<T>(:final failure) => FailureResult(failure),
  };

  /// Runs [action] and converts any thrown exception into a typed failure.
  static Future<Result<T>> guard<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } catch (error, stackTrace) {
      return FailureResult(ErrorMapper.map(error, stackTrace));
    }
  }
}

final class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;

  @override
  String toString() => 'Success($data)';
}

final class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  final AppFailure failure;

  @override
  String toString() => 'FailureResult(${failure.message})';
}
