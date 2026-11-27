import 'package:flutter/material.dart';

void main() {
  runApp(const CampoServApp());
}

class CampoServApp extends StatelessWidget {
  const CampoServApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampoServ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'CampoServ',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('App del técnico — en construcción'),
            ],
          ),
        ),
      ),
    );
  }
}
