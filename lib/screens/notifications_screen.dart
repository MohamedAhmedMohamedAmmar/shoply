import 'package:flutter/material.dart';
import '../theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _read = false;

  // Placeholder items: the list is cut off in the screenshot.
  static const _items = [
    (Icons.local_shipping_outlined, 'Order shipped', 'Order #SH-20481 is on the way.'),
    (Icons.local_offer_outlined, 'Up to 40% off', 'New deals are available today.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: shopBar('Notifications', actions: [
          IconButton(
              tooltip: 'Mark all as read',
              icon: const Icon(Icons.done_all),
              onPressed: () => setState(() => _read = true)),
        ]),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('TODAY', style: TextStyle(color: kMuted, fontSize: 12)),
          const SizedBox(height: 8),
          for (final (icon, title, body) in _items)
            Card(
              elevation: 0,
              color: _read ? Colors.white : kTint,
              child: ListTile(
                leading: Icon(icon, color: kPrimary),
                title: Text(title, style: kBold.copyWith(fontSize: 14)),
                subtitle: Text(body, style: const TextStyle(fontSize: 12)),
              ),
            ),
        ]),
      );
}