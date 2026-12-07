class AppException implements Exception {
  AppException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}
