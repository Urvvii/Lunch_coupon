//signup_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'otp_verification_page.dart';
import 'login_page.dart';
import 'config.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final employeeIdController = TextEditingController();
  final nameController = TextEditingController();
  final departmentController = TextEditingController();
  final phoneController = TextEditingController();

  bool isEmployeeValid = false;
  bool isLoading = false;

  static const sjvnBlue = Color(0xFF0A4DA2);
  static const sjvnLightBlue = Color(0xFFE8F0FF);

  @override
  void dispose() {
    employeeIdController.dispose();
    nameController.dispose();
    departmentController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  void _show(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  Map<String, dynamic>? _tryDecodeMap(String raw) {
    final t = raw.trimLeft();
    if (t.startsWith('<!doctype') || t.startsWith('<html') || t.startsWith('<')) return null;
    if (!(t.startsWith('{'))) return null;
    try {
      final d = jsonDecode(raw);
      return d is Map<String, dynamic> ? d : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _autoFillEmployee(String empId) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/auth/check-id/$empId'),
        headers: const {'Accept': 'application/json'},
      );

      final decoded = _tryDecodeMap(res.body);
      if (decoded == null) {
        _clearEmployee();
        return;
      }

      String? name;
      String? department;

      if (decoded['data'] != null && decoded['data'] is Map) {
        name = decoded['data']['name']?.toString();
        department = decoded['data']['department']?.toString();
      } else {
        name = decoded['name']?.toString();
        department = decoded['department']?.toString();
      }

      if (name != null && name.isNotEmpty) {
        setState(() {
          nameController.text = name!;
          departmentController.text = department ?? '';
          isEmployeeValid = true;
        });
      } else {
        _clearEmployee();
      }
    } catch (_) {
      _clearEmployee();
    }
  }

  void _clearEmployee() {
    setState(() {
      isEmployeeValid = false;
      nameController.clear();
      departmentController.clear();
    });
  }

  Future<void> _startOtp() async {
    final empId = employeeIdController.text.trim().toUpperCase();
    final phone = phoneController.text.trim();

    if (!isEmployeeValid) {
      _show("Invalid Employee ID");
      return;
    }

    if (phone.length != 10) {
      _show("Enter valid 10-digit phone number");
      return;
    }

    setState(() => isLoading = true);

    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/api/auth/login-request'),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          "employeeId": empId,
          "phone": phone,
        }),
      );

      if (res.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OTPVerificationPage(empId: empId, phone: phone),
          ),
        );
      } else {
        _show("OTP request failed (HTTP ${res.statusCode})");
      }
    } catch (_) {
      _show("Cannot reach server");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: sjvnBlue,
        title: const Text("SJVN Employee Signup"),
      ),
      body: Container(
        color: sjvnLightBlue,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _field(
              employeeIdController,
              "Employee ID",
              onChanged: (v) {
                if (v.length == 5) {
                  _autoFillEmployee(v.toUpperCase());
                } else if (v.length < 5) {
                  _clearEmployee();
                }
              },
            ),
            _field(nameController, "Name", readOnly: true),
            _field(departmentController, "Department", readOnly: true),
            _field(phoneController, "Phone Number", keyboard: TextInputType.phone),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: sjvnBlue),
              onPressed: isLoading ? null : _startOtp,
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Verify Phone & Continue"),
            ),
            TextButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              ),
              child: const Text("Already registered? Login"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
      TextEditingController c,
      String label, {
        bool readOnly = false,
        TextInputType keyboard = TextInputType.text,
        void Function(String)? onChanged,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        readOnly: readOnly,
        keyboardType: keyboard,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}