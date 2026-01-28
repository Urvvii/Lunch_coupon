class AuthService {
  // JWT token or session token
  static String? token;

  // User data received from backend
  static Map<String, dynamic>? user;

  // Convenience accessors
  static bool get isLoggedIn => token != null && user != null;

  static bool get isAdmin => user?['is_admin'] == true;
  static String get name => user?['name'] ?? 'User';
  static String get employeeId => user?['id'] ?? '';
  static String get department => user?['department'] ?? '';

  // Call this after a successful login
  static void initialize({
    required String authToken,
    required Map<String, dynamic> userData,
  }) {
    token = authToken;
    user = userData;
  }

  // Call this on logout
  static void clear() {
    token = null;
    user = null;
  }

  // New logout method for convenience
  static void logout() {
    clear();
    // Add more logout logic here if needed (e.g., revoke tokens, notify server)
  }
}
