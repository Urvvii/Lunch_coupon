import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'login_page.dart';
import 'otp_verification_page.dart';
import 'config.dart'; // ✅ Import your config for the IP address

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final TextEditingController employeeIdController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController departmentController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  bool isLoading = false;
  bool isEmployeeValid = false;

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // 1. Fetch details from MySQL via your Node.js API
  Future<void> _autoFillDetails(String empId) async {
    if (empId.isEmpty) return;

    try {
      final response = await http.get(Uri.parse('${AppConfig.apiBaseUrl}/api/auth/check-id/$empId'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          nameController.text = data['name'] ?? '';
          departmentController.text = data['department'] ?? '';
          isEmployeeValid = true;
        });
      } else {
        setState(() {
          isEmployeeValid = false;
          nameController.clear();
          departmentController.clear();
        });
      }
    } catch (e) {
      debugPrint("Check ID Error: $e");
    }
  }

  // 2. Register user into MySQL database
  Future<void> _registerWithEmail() async {
    final empId = employeeIdController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (!isEmployeeValid) {
      _showMessage("Please enter a valid Employee ID.");
      return;
    }

    if (email.isEmpty || password.isEmpty) {
      _showMessage("Email and Password are required.");
      return;
    }

    if (password != confirmPassword) {
      _showMessage("Passwords do not match.");
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/api/auth/register'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "employeeId": empId,
          "email": email,
          "phone": phone,
          "password": password,
        }),
      );

      if (response.statusCode == 201) {
        _showMessage("Registration Successful!");
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
      } else {
        final errorData = jsonDecode(response.body);
        _showMessage(errorData['message'] ?? "Registration failed.");
      }
    } catch (e) {
      _showMessage("Connection Error: Is your server running?");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _navigateToOTPPage() {
    final empId = employeeIdController.text.trim();
    final phone = phoneController.text.trim();

    if (!isEmployeeValid || phone.isEmpty) {
      _showMessage("Enter a valid Employee ID and phone number.");
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OTPVerificationPage(
          empId: empId,
          name: nameController.text.trim(),
          department: departmentController.text.trim(),
          phone: phone,
        ),
      ),
    );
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
                  const Text("Sign Up", style: TextStyle(fontSize: 36, color: Colors.amberAccent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 30),
                  _buildTextField(employeeIdController, "Employee ID", Icons.badge, onChanged: (val) {
                    if (val.length >= 4) _autoFillDetails(val);
                  }),
                  _buildTextField(nameController, "Name", Icons.person, readOnly: true),
                  _buildTextField(departmentController, "Department", Icons.business, readOnly: true),
                  _buildTextField(emailController, "Email", Icons.email, keyboardType: TextInputType.emailAddress),
                  _buildTextField(phoneController, "Phone", Icons.phone, keyboardType: TextInputType.phone),
                  _buildTextField(passwordController, "Set Password", Icons.lock, obscure: true),
                  _buildTextField(confirmPasswordController, "Confirm Password", Icons.lock_outline, obscure: true),
                  const SizedBox(height: 24),
                  if (isLoading)
                    const CircularProgressIndicator(color: Colors.amber)
                  else
                    Column(
                      children: [
                        _actionButton("Sign Up with Email", Icons.person_add, _registerWithEmail),
                        _actionButton("Sign Up with Phone OTP", Icons.sms, _navigateToOTPPage),
                      ],
                    ),
                  TextButton(
                    onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage())),
                    child: const Text("Already have an account? Log in", style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon,
      {bool readOnly = false, bool obscure = false, TextInputType keyboardType = TextInputType.text, void Function(String)? onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        readOnly: readOnly,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: const TextStyle(color: Colors.black87),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white.withOpacity(0.95),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amber.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }
}