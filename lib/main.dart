import 'package:flutter/material.dart';
import 'package:ble_passive_sensing/ui/core/ui/home/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BLE Passive Sensing',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true, // Enable Material 3
      ),
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}
