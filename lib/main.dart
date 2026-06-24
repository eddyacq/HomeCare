import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/services/fcm/fcm_service.dart';
import 'firebase_options.dart';
import 'core/services/auth/auth_service.dart';
import 'pages/splash_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await FcmService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HomeCare Connect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF185FA5),
        ),
        useMaterial3: true,
        fontFamily: 'Inter',
      ),
      home: const SplashPage(),
    );
  }
}