/// Error returned by the server with its machine-readable `code`.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.code, [this.message]);

  final int statusCode;
  final String code;
  final String? message;

  @override
  String toString() => 'ApiException($statusCode, $code${message == null ? '' : ', $message'})';
}

/// The server could not be reached; the caller should retry later.
class NetworkException implements Exception {
  const NetworkException(this.cause);

  final Object cause;

  @override
  String toString() => 'NetworkException($cause)';
}

/// The device was revoked or the person deactivated (docs/SPEC.md §6).
class DeviceRevokedException extends ApiException {
  const DeviceRevokedException() : super(401, 'device_revoked');
}
