import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

import 'admin_page.dart';
import 'home_page.dart';
import 'signup_page.dart';
import 'forgot_password_page.dart';
import 'auth_service.dart';
import 'config.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final employeeIdController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  static const sjvnBlue = Color(0xFF0A4DA2);

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _loginWithEmployeeId() async {
    final employeeId = employeeIdController.text.trim().toUpperCase();
    final password = passwordController.text.trim();

    if (employeeId.isEmpty || password.isEmpty) {
      _showError("Please fill in all fields");
      return;
    }

    setState(() => isLoading = true);

    try {
      final uri = Uri.parse(AppConfig.login);

      // ✅ GUARANTEED visibility
      _showError("Hitting: $uri");

      // ✅ Also print to Run tab
      print('📡 LOGIN POST => $uri');

      final response = await http
          .post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          // send both keys to be safe with backend naming
          'employeeId': employeeId,
          'employee_id': employeeId,
          'password': password,
        }),
      )
          .timeout(const Duration(seconds: 15));

      final bodyText = utf8.decode(response.bodyBytes);

      print('📦 STATUS => ${response.statusCode}');
      print('📦 CONTENT-TYPE => ${response.headers['content-type']}');
      print(
        '📦 BODY(head) => ${bodyText.substring(0, bodyText.length > 300 ? 300 : bodyText.length)}',
      );

      // ✅ HTML detection (wrong endpoint/proxy/fallback)
      final trimmed = bodyText.trimLeft();
      if (trimmed.startsWith('<!DOCTYPE') ||
          trimmed.startsWith('<html') ||
          trimmed.startsWith('<')) {
        final head =
        trimmed.substring(0, trimmed.length > 120 ? 120 : trimmed.length);
        _showError("HTML received. Wrong API URL. Head: $head");
        return;
      }

      // ✅ JSON decode
      dynamic data;
      try {
        data = jsonDecode(bodyText);
      } on FormatException catch (e) {
        _showError("Invalid JSON from server: $e");
        return;
      }

      if (response.statusCode == 200) {
        // expected: { token: "...", user: {...} }
        final token =
            (data is Map ? data['token'] : null)?.toString() ?? '';
        final rawUser = (data is Map) ? data['user'] : null;

        if (token.isEmpty || rawUser == null) {
          _showError("Login response missing token/user");
          return;
        }

        // ✅ FIX: cast Map<dynamic,dynamic> -> Map<String,dynamic>
        final Map<String, dynamic> user =
        Map<String, dynamic>.from(rawUser as Map);

        AuthService.token = token;
        AuthService.user = user;

        final bool isAdmin =
            user['is_admin'] == 1 || user['is_admin'] == true;

        final String name = (user['name'] ?? 'User').toString();
        final String empId =
        (user['id'] ?? user['employee_id'] ?? '').toString();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => isAdmin
                ? AdminPage(adminName: name, jwtToken: token)
                : LunchifyHomePage(
              employeeName: name,
              employeeId: empId,
            ),
          ),
        );
      } else {
        // handle {message:"..."} or {error:"..."}
        final msg = (data is Map)
            ? (data['message'] ?? data['error'] ?? 'Login failed').toString()
            : 'Login failed (non-JSON response)';
        _showError("HTTP ${response.statusCode}: $msg");
      }
    } on SocketException catch (e) {
      print('LOGIN SocketException => ${e.message}');
      _showError("SocketException: ${e.message}");
    } on TimeoutException {
      print('LOGIN TimeoutException => timeout');
      _showError("Timeout: Server took too long to respond");
    } on HttpException catch (e) {
      print('LOGIN HttpException => $e');
      _showError("HttpException: $e");
    } catch (e) {
      print('LOGIN ERROR => $e');
      _showError("Error: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    employeeIdController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE8F0FF), Color(0xFFC9DCFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 28),
                padding: const EdgeInsets.symmetric(
                  vertical: 36,
                  horizontal: 28,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.business, size: 46, color: sjvnBlue),
                    const SizedBox(height: 18),
                    Text(
                      "SJVN",
                      style: GoogleFonts.inter(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: sjvnBlue,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: employeeIdController,
                      decoration: const InputDecoration(
                        labelText: 'Employee ID',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      onSubmitted: (_) => _loginWithEmployeeId(),
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: sjvnBlue,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: isLoading ? null : _loginWithEmployeeId,
                        child: isLoading
                            ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                            : const Text("Login"),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotPasswordPage(),
                            ),
                          ),
                          child: const Text("Forgot Password?"),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignUpPage(),
                            ),
                          ),
                          child: const Text("Sign up"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}