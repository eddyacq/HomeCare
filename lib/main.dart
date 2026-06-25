import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/services/fcm/fcm_service.dart';
import 'pages/splash_page.dart';

// Global navigator key — lets FcmService push a screen on notification
// tap without needing a BuildContext of its own. Declared at top level
// so both main.dart and fcm_service.dart can reference the same instance.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FcmService.setNavigatorKey(navigatorKey);
  await FcmService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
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