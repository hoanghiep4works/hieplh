import 'package:flutter/material.dart';

import 'screens/home.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(TinHocNhiApp(store: await AppStore.load()));
}

class TinHocNhiApp extends StatelessWidget {
  final AppStore store;
  const TinHocNhiApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tin Học Nhí',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2D7FF9)),
        scaffoldBackgroundColor: const Color(0xFFF2F7FF),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 56),
            textStyle:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      home: HomeScreen(store: store),
    );
  }
}
