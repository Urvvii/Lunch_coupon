class AppConfig {
  static const bool useNgrok = false;

  // ✅ Updated with your Mac's IP for SJVNWiFi
  static const String _localBaseUrl = 'http://172.16.19.193:3001';

  static String get apiBaseUrl => _localBaseUrl;

  // --- Auth Endpoints ---
  static String get login => '$apiBaseUrl/api/auth/login';
  static String get register => '$apiBaseUrl/api/auth/register';
  static String checkId(String empId) => '$apiBaseUrl/api/auth/check-id/$empId';

  // --- QR & Menu Endpoints ---
  static String get generateQr => '$apiBaseUrl/api/qr/generate-qr';
  static String get scanQr => '$apiBaseUrl/api/qr/scan';
  static String get menuEndpoint => '$apiBaseUrl/api/menu/menu';
  static String get updateMenuEndpoint => '$apiBaseUrl/api/menu/menu/update';
  static String get snacks => '$apiBaseUrl/api/snacks';

  // --- Lunch & Fruit Order Endpoints ---
  static String get orderFruitLunch => '$apiBaseUrl/api/fruit-lunch-orders/order-fruit-lunch';
  static String get fruitLunchOrders => '$apiBaseUrl/api/fruit-lunch-orders';
  static String get foodLunchOrders  => '$apiBaseUrl/api/food-lunch-orders';

  // ✅ FIX: These were missing and causing your build errors
  static String get fruitLunchOrdersDetails => '$apiBaseUrl/api/fruit-lunch-orders/requests';
  static String get foodLunchOrdersDetails  => '$apiBaseUrl/api/food-lunch-orders/requests';

  // --- Admin & Support Endpoints ---
  static String get snackOrders => '$apiBaseUrl/api/snack-orders';
  static String get resetFoodLunchOrders => '$apiBaseUrl/api/food-lunch-orders/reset';
  static String checkFoodLunchOrder = '$apiBaseUrl/api/food-lunch-orders/checkFoodLunchOrder';
  static String couponsFor(String employeeId) => '$apiBaseUrl/api/coupons/$employeeId';
}