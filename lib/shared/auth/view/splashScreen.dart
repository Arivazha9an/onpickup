// lib/shared/auth/view/splashScreen.dart
import 'package:flutter/material.dart';
import 'package:onpick/main.dart';

import '../../../customer/view/homescreen.dart';
import '../../../driver/view/Ride/DriverDashboardScreen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() async {
    // GIF duration approx (adjust if needed)
    await Future.delayed(const Duration(seconds: 7));
    _navigate();
  }

  void _navigate() {
    if (_hasNavigated) return;
    _hasNavigated = true;

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AppShell()),
      // MaterialPageRoute(builder: (_) =>  HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SizedBox.expand(
        child: Image.asset(
          'assets/videos/splashscreen.gif',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}