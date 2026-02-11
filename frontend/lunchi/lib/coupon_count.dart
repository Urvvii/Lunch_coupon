import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

class CouponStatusPage extends StatefulWidget {
  final String employeeId;

  const CouponStatusPage({
    super.key,
    required this.employeeId,
  });

  @override
  State<CouponStatusPage> createState() => _CouponStatusPageState();
}

class _CouponStatusPageState extends State<CouponStatusPage> {
  bool isLoading = true;
  String? error;

  String name = '';
  int couponsUsed = 0;
  int couponsLeft = 0;
  int monthlyLimit = 0;

  final Color accentOrange = const Color(0xFFFF715B);
  final Color backgroundColor = const Color(0xFFFFF7ED);

  @override
  void initState() {
    super.initState();
    _fetchCoupons();
  }

  Future<void> _fetchCoupons() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/coupons/${widget.employeeId}'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          name = data['name'] ?? '';
          couponsUsed = data['couponsUsed'] ?? 0;
          couponsLeft = data['couponsLeft'] ?? 0;
          monthlyLimit = data['monthlyLimit'] ?? 0;
          isLoading = false;
        });
      } else {
        throw Exception('Failed to load coupons');
      }
    } catch (e) {
      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  Widget _infoCard(String title, int value, IconData icon) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          children: [
            Icon(icon, color: accentOrange, size: 32),
            const SizedBox(height: 12),
            Text(
              value.toString(),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: accentOrange,
        title: const Text("Coupon Status"),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
        child: Text(
          error!,
          style: const TextStyle(color: Colors.red),
        ),
      )
          : Padding(
        padding:
        const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Hello, $name 👋",
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _infoCard(
                  "Coupons Used",
                  couponsUsed,
                  Icons.remove_circle_outline,
                ),
                _infoCard(
                  "Coupons Left",
                  couponsLeft,
                  Icons.confirmation_number_outlined,
                ),
                _infoCard(
                  "Monthly Limit",
                  monthlyLimit,
                  Icons.calendar_month,
                ),
              ],
            ),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton.icon(
                onPressed: _fetchCoupons,
                icon: const Icon(Icons.refresh),
                label: const Text("Refresh"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentOrange,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
