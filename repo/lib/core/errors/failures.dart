import 'package:equatable/equatable.dart';

/// Tüm domain hataları için kök sınıf.
sealed class Failure extends Equatable {
  const Failure(this.message, {this.cause});
  final String message;
  final Object? cause;

  @override
  List<Object?> get props => [message, cause];

  @override
  String toString() => '$runtimeType($message)';
}

class PermissionFailure extends Failure {
  const PermissionFailure(super.message, {super.cause});
}

class BluetoothFailure extends Failure {
  const BluetoothFailure(super.message, {super.cause});
}

class CryptoFailure extends Failure {
  const CryptoFailure(super.message, {super.cause});
}

class StorageFailure extends Failure {
  const StorageFailure(super.message, {super.cause});
}

class RoutingFailure extends Failure {
  const RoutingFailure(super.message, {super.cause});
}

class SerializationFailure extends Failure {
  const SerializationFailure(super.message, {super.cause});
}
