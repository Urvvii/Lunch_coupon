import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'config.dart'; // Make sure this path is correct based on your project structure

class CouponCount extends StatefulWidget {
  final String employeeId;

  const CouponCount({super.key, required this.employeeId});

  @override
  State<CouponCount> createState() => _CouponCountState();
}

class _CouponCountState extends State<CouponCount> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _couponData;

  @override
  void initState() {
    super.initState();
    _fetchCouponData();
  }

  Future<void> _fetchCouponData() async {
    final url = Uri.parse('${AppConfig.apiBaseUrl}/api/coupons/${widget.employeeId}');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        setState(() {
          _couponData = json.decode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = "Server error: ${response.statusCode}";
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Failed to fetch data: $e";
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Coupons Summary"),
        backgroundColor: Colors.deepOrange,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/coupon_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Container(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.orange)
                  : _errorMessage != null
                  ? Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                textAlign: TextAlign.center,
              )
                  : _buildCouponCard(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCouponCard() {
    final name = _couponData?['name'] ?? 'Employee';
    final couponsUsed = _couponData?['couponsUsed'] ?? 0;
    final couponsLeft = _couponData?['couponsLeft'] ?? 0;
    final monthlyLimit = _couponData?['monthlyLimit'] ?? 16;

    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "$name's Coupon Summary",
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.deepOrange,
            ),
          ),
          const SizedBox(height: 24),
          Text("Coupons Used: $couponsUsed", style: const TextStyle(fontSize: 20)),
          Text("Coupons Left: $couponsLeft", style: const TextStyle(fontSize: 20)),
          Text("Monthly Limit: $monthlyLimit", style: const TextStyle(fontSize: 20)),
        ],
      ),
    );
  }
}
