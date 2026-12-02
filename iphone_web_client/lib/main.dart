import 'package:flutter/material.dart';
import 'screens/login_page.dart';

void main() {
  runApp(const IphonePredictionApp());
}

class IphonePredictionApp extends StatelessWidget {
  const IphonePredictionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prediksi Harga iPhone XGBoost',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}