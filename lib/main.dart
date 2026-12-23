import 'package:flutter/material.dart';
import 'theme.dart';
import 'screens/checkout_screen.dart';
import 'screens/order_success_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/search_screen.dart';

void main() => runApp(const ShoplyApp());

class ShoplyApp extends StatelessWidget {
  const ShoplyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Shoply',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: kPrimary, primary: kPrimary),
          scaffoldBackgroundColor: kBg,
          appBarTheme: const AppBarTheme(
              backgroundColor: kBg,
              centerTitle: true,
              scrolledUnderElevation: 0,
              titleTextStyle:
                  TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kText)),
        ),
        routes: {
          '/': (_) => const DemoMenu(),
          '/checkout': (_) => const CheckoutScreen(),
          '/success': (_) => const OrderSuccessScreen(),
          '/notifications': (_) => const NotificationsScreen(),
          '/search': (_) => const SearchScreen(),
        },
      );
}

/// Temporary menu to open each screen. Replace with your Home screen.
class DemoMenu extends StatelessWidget {
  const DemoMenu({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: shopBar('Shoply'),
        body: ListView(children: [
          for (final r in ['checkout', 'success', 'notifications', 'search'])
            ListTile(title: Text(r), onTap: () => Navigator.pushNamed(context, '/$r')),
        ]),
      );
}