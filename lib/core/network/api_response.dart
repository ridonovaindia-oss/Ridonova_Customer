/// Generic wrapper class for all API responses
class ApiResponse<T> {
  final bool isSuccess;
  final T? data;
  final String? message;
  final int? statusCode;
  final dynamic errors;

  ApiResponse({
    required this.isSuccess,
    this.data,
    this.message,
    this.statusCode,
    this.errors,
  });

  /// Factory for successful responses
  factory ApiResponse.success(
    T? data, {
    int? statusCode,
    String? message,
    dynamic errors,
  }) {
    return ApiResponse<T>(
      isSuccess: true,
      data: data,
      statusCode: statusCode,
      message: message,
      errors: errors,
    );
  }

  /// Factory for failed responses
  factory ApiResponse.failure(
    String message, {
    int? statusCode,
    dynamic errors,
  }) {
    return ApiResponse<T>(
      isSuccess: false,
      message: message,
      statusCode: statusCode,
      errors: errors,
    );
  }
}
