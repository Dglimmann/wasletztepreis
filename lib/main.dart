import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform, // ← nötig für Windows!
  );

  // -------------------- Debug-Filter --------------------
  FlutterError.onError = (FlutterErrorDetails details) {
    final message = details.exceptionAsString();

    if (message.contains(
      "sent a message from native to Flutter on a non-platform thread",
    )) {
      return;
    }

    FlutterError.dumpErrorToConsole(details);
  };
  // ------------------------------------------------------

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WasLetztePreis',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.amber),
      home: SplashScreen(),
    );
  }
}
