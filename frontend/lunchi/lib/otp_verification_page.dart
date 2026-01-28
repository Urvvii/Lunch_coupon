import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_page.dart';

class OTPVerificationPage extends StatefulWidget {
  final String empId;
  final String name;
  final String department;
  final String phone;

  const OTPVerificationPage({
    super.key,
    required this.empId,
    required this.name,
    required this.department,
    required this.phone,
  });

  @override
  State<OTPVerificationPage> createState() => _OTPVerificationPageState();
}

class _OTPVerificationPageState extends State<OTPVerificationPage> {
  final TextEditingController otpController = TextEditingController();

  String verificationId = '';
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _sendOTP();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _sendOTP() async {
    setState(() => isLoading = true);
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: widget.phone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto-verification on Android (optional)
      },
      verificationFailed: (FirebaseAuthException e) {
        _showMessage("Verification failed: ${e.message}");
        setState(() => isLoading = false);
      },
      codeSent: (String verId, int? resendToken) {
        setState(() {
          verificationId = verId;
          isLoading = false;
        });
        _showMessage("OTP sent to ${widget.phone}");
      },
      codeAutoRetrievalTimeout: (String verId) {
        verificationId = verId;
      },
    );
  }

  Future<void> _verifyOTP() async {
    final otp = otpController.text.trim();
    if (otp.isEmpty) {
      _showMessage("Enter OTP");
      return;
    }

    setState(() => isLoading = true);
    try {
      final PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      );

      final UserCredential result = await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = result.user;

      if (user != null) {
        final existing = await FirebaseFirestore.instance
            .collection('users')
            .where('id', isEqualTo: widget.empId)
            .get();

        if (existing.docs.isNotEmpty && existing.docs.first.data().containsKey('phone')) {
          _showMessage("This Employee ID is already registered.");
          setState(() => isLoading = false);
          return;
        }

        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'id': widget.empId,
          'name': widget.name,
          'department': widget.department,
          'phone': widget.phone,
          'isAdmin': false,
          'createdAt': Timestamp.now(),
          'phoneVerified': true,
        });

        _showMessage("Phone verified. Account created!");
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
              (route) => false,
        );
      }
    } catch (e) {
      _showMessage("OTP Verification failed: ${e.toString()}");
    }
    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Image.asset(
            "assets/images/8BAE09D1-7DE6-42A7-BD6E-D33305007554.jpeg",
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
          Container(color: Colors.black.withOpacity(0.5)),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const Text(
                    "Verify Phone",
                    style: TextStyle(
                      fontSize: 32,
                      color: Colors.amberAccent,
                      fontFamily: 'PlayfairDisplay',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Enter the OTP sent to your phone number",
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: otpController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      labelText: "OTP",
                      prefixIcon: const Icon(Icons.sms),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.9),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: isLoading ? null : _verifyOTP,
                    icon: const Icon(Icons.verified),
                    label: const Text("Verify & Create Account"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  TextButton(
                    onPressed: isLoading ? null : _sendOTP,
                    child: const Text("Resend OTP", style: TextStyle(color: Colors.white70)),
                  ),
                  if (isLoading) const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
