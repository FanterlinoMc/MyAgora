enum MarketplaceOperationStatus {
  idle,
  loading,
  success,
  error,
  stale,
}

class MarketplaceOperationError {
  final String code;
  final String message;
  final String action;

  const MarketplaceOperationError({
    required this.code,
    required this.message,
    required this.action,
  });

  factory MarketplaceOperationError.fromMap(Map<String, dynamic> map) {
    return MarketplaceOperationError(
      code: map['code']?.toString() ?? 'unknown_error',
      message: map['message']?.toString() ?? 'Unable to complete the request.',
      action: map['action']?.toString() ?? 'Please try again.',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'message': message,
      'action': action,
    };
  }
}

class MarketplaceOperationResult<T> {
  final bool success;
  final T? data;
  final MarketplaceOperationError? error;
  final MarketplaceOperationStatus status;
  final List<String> warnings;

  const MarketplaceOperationResult({
    required this.success,
    this.data,
    this.error,
    this.status = MarketplaceOperationStatus.success,
    this.warnings = const [],
  });

  factory MarketplaceOperationResult.success(
    T? data, {
    MarketplaceOperationStatus status = MarketplaceOperationStatus.success,
    List<String> warnings = const [],
  }) {
    return MarketplaceOperationResult<T>(
      success: true,
      data: data,
      status: status,
      warnings: warnings,
    );
  }

  factory MarketplaceOperationResult.failure({
    required String code,
    required String message,
    required String action,
    T? data,
    MarketplaceOperationStatus status = MarketplaceOperationStatus.error,
    List<String> warnings = const [],
  }) {
    return MarketplaceOperationResult<T>(
      success: false,
      data: data,
      error: MarketplaceOperationError(
        code: code,
        message: message,
        action: action,
      ),
      status: status,
      warnings: warnings,
    );
  }

  factory MarketplaceOperationResult.fromMap(
    Map<String, dynamic> map,
    T? Function(dynamic rawData) decoder,
  ) {
    return MarketplaceOperationResult<T>(
      success: map['success'] == true,
      data: decoder(map['data']),
      error: map['error'] is Map<String, dynamic>
          ? MarketplaceOperationError.fromMap(
              map['error'] as Map<String, dynamic>,
            )
          : null,
      status: _statusFromWire(map['status']?.toString()),
      warnings: (map['warnings'] as List<dynamic>? ?? const [])
          .map((warning) => warning.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap([Object? Function(T? data)? encoder]) {
    return {
      'success': success,
      'data': encoder != null ? encoder(data) : data,
      'error': error?.toMap(),
      'status': status.name,
      'warnings': warnings,
    };
  }

  MarketplaceOperationResult<T> copyWith({
    bool? success,
    T? data,
    MarketplaceOperationError? error,
    MarketplaceOperationStatus? status,
    List<String>? warnings,
  }) {
    return MarketplaceOperationResult<T>(
      success: success ?? this.success,
      data: data ?? this.data,
      error: error ?? this.error,
      status: status ?? this.status,
      warnings: warnings ?? this.warnings,
    );
  }

  static MarketplaceOperationStatus _statusFromWire(String? rawStatus) {
    return MarketplaceOperationStatus.values.firstWhere(
      (status) => status.name == rawStatus,
      orElse: () => MarketplaceOperationStatus.success,
    );
  }
}
