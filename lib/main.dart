import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/cart_provider.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const SupermarketApp());
}

class SupermarketApp extends StatelessWidget {
  const SupermarketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CartProvider(),
      child: MaterialApp(
        title: 'تسيير سوبرماركات',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        // يجعل التطبيق كاملاً من اليمين لليسار
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          );
        },
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF1B5E20),
          fontFamily: 'Roboto',
          appBarTheme: const AppBarTheme(centerTitle: true),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
