import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'config.dart';
import 'login_page.dart';
import 'today_menu.dart';
import 'qr_buy_lunch_page.dart';
import 'snack_order_employee.dart';
import 'coupon_count.dart';
import 'snack_order_status_page.dart';
import 'auth_service.dart';

class LunchifyHomePage extends StatefulWidget {
  final String employeeName;
  final String employeeId;

  const LunchifyHomePage({
    super.key,
    required this.employeeName,
    required this.employeeId,
  });

  @override
  State<LunchifyHomePage> createState() => _LunchifyHomePageState();
}

class _LunchifyHomePageState extends State<LunchifyHomePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  int _couponCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _fadeIn = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.forward();
    _fetchCouponCount();
  }

  Future<void> _fetchCouponCount() async {
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/coupons/${widget.employeeId}'),
        headers: {
          'Authorization': 'Bearer ${AuthService.token}',
        },
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          _couponCount = data['couponsUsed'] ?? 0;
          _isLoading = false;
        });
      } else {
        throw Exception('Failed to load coupons');
      }
    } catch (e) {
      debugPrint("❌ Error fetching coupons: $e");
      setState(() => _isLoading = false);
    }
  }

  void _logout(BuildContext context) {
    AuthService.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accentOrange = const Color(0xFFFF715B);
    final darkGray = const Color(0xFF222222);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED), // subtle warm tone
      body: Stack(
        children: [
          // Gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFF715B), Color(0xFFFEF2E4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // Content with fade animation
          FadeTransition(
            opacity: _fadeIn,
            child: SafeArea(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.amber))
                  : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "Hi, ${widget.employeeName}",
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: darkGray,
                        fontFamily: 'PlayfairDisplay',
                        letterSpacing: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Welcome to Lunchify!",
                      style: TextStyle(
                        fontSize: 20,
                        color: darkGray.withOpacity(0.7),
                        fontFamily: 'PlayfairDisplay',
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 40),

                    _animatedButton(
                      icon: Icons.restaurant_menu,
                      label: "Today's Menu",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TodayMenuPage()),
                      ),
                      gradientColors: [accentOrange, Colors.deepOrangeAccent],
                    ),

                    _animatedButton(
                      icon: Icons.confirmation_num,
                      label: "Coupons Used: $_couponCount",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CouponCount(employeeId: widget.employeeId),
                        ),
                      ),
                      gradientColors: [accentOrange, Colors.deepOrangeAccent],
                    ),

                    _animatedButton(
                      icon: Icons.qr_code_scanner,
                      label: "Buy Lunch & Show QR",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BuyLunchQrPage(
                            employeeId: widget.employeeId,
                            employeeName: widget.employeeName,
                          ),
                        ),
                      ),
                      gradientColors: [accentOrange, Colors.deepOrangeAccent],
                    ),

                    _animatedButton(
                      icon: Icons.fastfood,
                      label: "Snacks Order",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EmployeeSnackOrderPage(employeeId: widget.employeeId),
                        ),
                      ),
                      gradientColors: [accentOrange, Colors.deepOrangeAccent],
                    ),

                    _animatedButton(
                      icon: Icons.receipt_long,
                      label: "Snack Order Status",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SnackOrderStatusPage(employeeId: widget.employeeId),
                        ),
                      ),
                      gradientColors: [accentOrange, Colors.deepOrangeAccent],
                    ),

                    _animatedButton(
                      icon: Icons.logout,
                      label: "Logout",
                      onTap: () => _logout(context),
                      gradientColors: [Colors.red.shade700, Colors.red.shade900],
                    ),

                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _animatedButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required List<Color> gradientColors,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: gradientColors.last.withOpacity(0.5),
                blurRadius: 15,
                spreadRadius: 1,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              splashColor: Colors.black.withOpacity(0.2),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 26, color: Colors.white),
                    const SizedBox(width: 16),
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                          shadows: [
                            Shadow(
                              blurRadius: 5,
                              color: Colors.black26,
                              offset: Offset(0, 2),
                            )
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
