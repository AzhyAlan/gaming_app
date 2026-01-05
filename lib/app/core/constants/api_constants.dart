/// API constants for RAWG.io and custom backend.
abstract class ApiConstants {
  // RAWG.io API
  static const String rawgBaseUrl = 'https://api.rawg.io/api';
  static const String rawgApiKey = 'YOUR_RAWG_API_KEY'; // Replace with your key

  // Custom Backend API
  static const String backendBaseUrl = 'http://localhost:3000/api';

  // Endpoints
  static const String games = '/games';
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String library = '/library';
  static const String profile = '/auth/me';

  // Request timeout
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
