import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'update_full_menu_page.dart';
import 'fruit_lunch_orders_page.dart';
import 'food_lunch_orders_page.dart';
import 'qr_scanner.dart';
import 'snacks_orders_page.dart';
import 'snack_requests_page.dart';
import 'admin_pending_requests_page.dart';
import 'login_page.dart';

class AdminPage extends StatelessWidget {
  final String adminName;
  final String jwtToken;

  const AdminPage({
    super.key,
    required this.adminName,
    required this.jwtToken,
  });

  // Gentle, warm gradient background matching the professional style
  final List<Color> backgroundGradient = const [
    Color(0xFFFFECE5), // warm ivory
    Color(0xFFFFD9C9), // soft peach
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: backgroundGradient,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  "Hi, $adminName",
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4E342E), // rich brown
                    fontFamily: 'PlayfairDisplay',
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Welcome to Lunchify!",
                  style: TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFF6D4C41), // lighter brown
                  ),
                ),
                const SizedBox(height: 30),
                _buildButton(
                  context,
                  icon: Icons.edit,
                  label: "Today's Menu",
                  onTap: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const UpdateFullMenuPage()),
                      ),
                ),
                _buildButton(
                  context,
                  icon: Icons.local_grocery_store,
                  label: "View Fruit Lunch Orders",
                  onTap: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FruitLunchOrdersPage()),
                      ),
                ),
                _buildButton(
                  context,
                  icon: Icons.restaurant_menu,
                  label: "View Food Lunch Orders",
                  onTap: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FoodLunchOrdersPage()),
                      ),
                ),
                _buildButton(
                  context,
                  icon: Icons.qr_code_scanner,
                  label: "Buy Lunch & Show QR",
                  onTap: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QRScannerPage(scannerId: adminName),
                        ),
                      ),
                ),
                _buildButton(
                  context,
                  icon: Icons.fastfood,
                  label: "Snacks Order",
                  onTap: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SnacksOrdersPage()),
                      ),
                ),
                _buildButton(
                  context,
                  icon: Icons.inbox,
                  label: "Snack Order Status",
                  onTap: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SnackRequestsPage()),
                      ),
                ),
                _buildButton(
                  context,
                  icon: Icons.pending_actions,
                  label: "Pending Delivery Requests",
                  onTap: () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AdminPendingRequestsPage()),
                      ),
                ),
                _buildButton(
                  context,
                  icon: Icons.logout,
                  label: "Logout",
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                          (route) => false,
                    );
                  },
                  isLogout: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButton(BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton.icon(
          icon: Icon(icon, color: Colors.white),
          label: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 17,
              color: Colors.white,
              fontFamily: 'Roboto',
            ),
          ),
          style: ElevatedButton.styleFrom(
            elevation: 5,
            backgroundColor: isLogout
                ? const Color(0xFFB33A3A) // logout button color
                : const Color(0xFFFF6F4E), // other buttons coral orange
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            shadowColor: Colors.black45,
          ),
          onPressed: onTap,
        ),
      ),
    );
  }
}