class Constants {
  // Backend URLs
  static const String baseUrl = 'http://localhost:8000'; // Change to your backend URL
  static const String wsUrl = 'ws://localhost:8000'; // WebSocket URL
  
  // API Endpoints
  static const String loginEndpoint = '/api/auth/login/';
  static const String registerEndpoint = '/api/auth/register/';
  static const String messagesEndpoint = '/api/messages/';
  
  // Storage Keys
  static const String tokenKey = 'token';
  static const String userIdKey = 'user_id';
  static const String userKey = 'user';
  
  // App Configuration
  static const int connectionTimeout = 30000; // 30 seconds
  static const int receiveTimeout = 30000; // 30 seconds
  
  // Pagination
  static const int defaultPageSize = 20;
  
  // Media
  static const int maxImageSize = 10 * 1024 * 1024; // 10MB
  static const int maxVideoSize = 50 * 1024 * 1024; // 50MB
  static const int maxAudioDuration = 300; // 5 minutes in seconds
}