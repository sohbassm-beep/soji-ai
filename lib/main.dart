import 'package:flutter/material.dart';
import 'voice_screen.dart';

void main() => runApp(const SojiApp());

class SojiApp extends StatelessWidget {
  const SojiApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'SOJI AI',
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: const Color(0xFF03080D),
      colorScheme: const ColorScheme.dark(primary: Color(0xFF35E7F5)),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF07131D), foregroundColor: Colors.white),
    ),
    home: const VoiceScreen(),
  );
}
