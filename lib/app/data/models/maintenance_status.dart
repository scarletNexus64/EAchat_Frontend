
class MaintenanceStatus {
  final bool maintenanceMode;
  final String message;
  final String estimatedDuration;
  final DateTime timestamp;

  MaintenanceStatus({
    required this.maintenanceMode,
    required this.message,
    required this.estimatedDuration,
    required this.timestamp,
  });

  factory MaintenanceStatus.fromJson(Map<String, dynamic> json) {
    return MaintenanceStatus(
      maintenanceMode: json['maintenance_mode'] ?? false,
      message: json['message'] ?? 'Application en maintenance',
      estimatedDuration: json['estimated_duration'] ?? 'quelques minutes',
      timestamp: json['timestamp'] != null 
          ? DateTime.tryParse(json['timestamp']) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  factory MaintenanceStatus.defaultStatus() {
    return MaintenanceStatus(
      maintenanceMode: false,
      message: '',
      estimatedDuration: '',
      timestamp: DateTime.now(),
    );
  }

  factory MaintenanceStatus.errorStatus() {
    return MaintenanceStatus(
      maintenanceMode: false,
      message: 'Impossible de vérifier le statut du service',
      estimatedDuration: 'quelques instants',
      timestamp: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'maintenance_mode': maintenanceMode,
      'message': message,
      'estimated_duration': estimatedDuration,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  bool get isActive => maintenanceMode;

  String get formattedMessage {
    if (!maintenanceMode) return '';
    
    String baseMessage = message.isNotEmpty ? message : 'Application en maintenance';
    
    if (estimatedDuration.isNotEmpty && estimatedDuration != 'quelques minutes') {
      return '$baseMessage\n\nDurée estimée : $estimatedDuration';
    }
    
    return baseMessage;
  }

  @override
  String toString() {
    return 'MaintenanceStatus(active: $maintenanceMode, message: "$message", duration: "$estimatedDuration")';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MaintenanceStatus &&
        other.maintenanceMode == maintenanceMode &&
        other.message == message &&
        other.estimatedDuration == estimatedDuration;
  }

  @override
  int get hashCode {
    return maintenanceMode.hashCode ^
        message.hashCode ^
        estimatedDuration.hashCode;
  }
}