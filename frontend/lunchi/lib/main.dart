import 'package:flutter/material.dart';
import 'intro_page.dart';
import 'login_page.dart';
import 'home_page.dart';
import 'admin_page.dart';
import 'auth_service.dart';

void main() {
  runApp(const LunchifyApp());
}

class LunchifyApp extends StatelessWidget {
  const LunchifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lunchify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'PlayfairDisplay',
        scaffoldBackgroundColor: Colors.transparent,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const IntroPage(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/auth': (context) => const AuthWrapper(),
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Redirect to login if not authenticated
    if (AuthService.token == null || AuthService.user == null) {
      return const LoginPage();
    }

    return AuthService.isAdmin
        ? AdminPage(
      adminName: AuthService.name,
      jwtToken: AuthService.token!,
    )
        : LunchifyHomePage(
      employeeName: AuthService.name,
      employeeId: AuthService.employeeId,
    );
  }
}
