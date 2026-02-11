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

      // ✅ FORCE LIGHT THEME
      theme: ThemeData(
        brightness: Brightness.light,
        fontFamily: 'PlayfairDisplay',
        scaffoldBackgroundColor: Colors.white, // 🔥 FIX
        primaryColor: Colors.black,

        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: TextStyle(color: Colors.black),
          border: OutlineInputBorder(),
        ),

        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Colors.black),
          bodyLarge: TextStyle(color: Colors.black),
        ),
      ),

      darkTheme: ThemeData.light(), // 🔥 disable dark mode
      themeMode: ThemeMode.light,   // 🔥 FORCE LIGHT MODE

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
