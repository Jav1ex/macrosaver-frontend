import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/auth_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://znsloiejwnalopdytwga.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inpuc2xvaWVqd25hbG9wZHl0d2dhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM4NTcxNDMsImV4cCI6MjA4OTQzMzE0M30.zcbjf1RRMscY5aCKVbMq1uFXz2q-RQ5QdgskgcF1mbA',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MacroSaver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0056D2)),
        useMaterial3: true,
      ),
      home: const AuthScreen(),
    );
  }
}
