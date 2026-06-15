import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_theme.dart';

class FakeAdScreen extends StatefulWidget {
  const FakeAdScreen({super.key});

  @override
  State<FakeAdScreen> createState() => _FakeAdScreenState();
}

class _FakeAdScreenState extends State<FakeAdScreen> {
  int  _secondsLeft = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // ── Fake Ad Content ──────────────────────
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('📢',
                      style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 20),
                  const Text(
                    'Advertisement',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your ad would appear here.\nUpgrade to a paid plan\nto remove ads forever!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Upgrade hint
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.correct.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppTheme.correct.withOpacity(0.4)),
                    ),
                    child: const Text(
                      '⭐ Upgrade to remove ads',
                      style: TextStyle(
                        color: AppTheme.correct,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Skip button (top right) ───────────────
            Positioned(
              top: 12,
              right: 12,
              child: _secondsLeft > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Skip in $_secondsLeft',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    )
                  : GestureDetector(
                      onTap: () => Navigator.pop(context, true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.correct,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          '✓  Done — Refill Hearts',
                          style: TextStyle(
                            color: AppTheme.background,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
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