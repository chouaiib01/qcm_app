import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/ad_quota_service.dart';
import 'services/admob_service.dart';
import 'services/ad_enforcement_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Enable offline data caching for the whole app.
  // This lets Basic/Advanced/Premium users use the app without
  // internet — Firestore automatically syncs any saved data
  // (points, stats, etc.) once the connection comes back.
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    // Already configured — safe to ignore
  }
  // Daily rewarded-ad quota (local SharedPreferences).
  await AdQuotaService.instance.load().catchError((e, st) {
    debugPrint('AdQuota load failed: \$e');
  });
  // AdMob SDK.
  await AdmobService.instance.init().catchError((e, st) {
    debugPrint('AdMob init failed: \$e');
  });
  await AdmobService.instance.preload().catchError((e, st) {
    debugPrint('AdMob preload failed: \$e');
  });
  // AdEnforcementService coordinates automatic rewarded-ad enforcement.
  await AdEnforcementService.instance.initialize();
  runApp(const QuizApp());
  }

class QuizApp extends StatelessWidget {
  const QuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QCM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeData,
      home: const SplashScreen(),
    );
  }
}