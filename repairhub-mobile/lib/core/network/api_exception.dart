enum ApiErrorKind {
  offline,
  unauthorized,
  forbidden,
  validation,
  notFound,
  server,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.kind,
    this.statusCode,
    this.fieldErrors = const <String, List<String>>{},
  });

  final String message;
  final ApiErrorKind kind;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  bool get isOffline => kind == ApiErrorKind.offline;

  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  String get detailedMessage {
    if (fieldErrors.isNotEmpty) {
      for (final list in fieldErrors.values) {
        if (list.isNotEmpty) return list.first;
      }
    }
    return message;
  }

  @override
  String toString() => detailedMessage;
}
