import 'package:flutter/material.dart';
import '../repository/notifications_repository.dart';
import '../model/shop_notification.dart';
import 'shoply_components.dart';

import 'shoply_screen.dart';

class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key, required this.repository, this.onBack});

  final NotificationsRepository repository;
  final VoidCallback? onBack;

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  late Future<List<ShopNotification>> _notifications;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _notifications = widget.repository.list();
  }

  Future<void> _markAllRead() async {
    await widget.repository.markSeen();
    if (!mounted) return;
    setState(_load);
  }

  String _timeLabel(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) return 'Announcement';
    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: shoplyCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: widget.onBack ?? () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back, color: shoplyInk),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: shoplyInk,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _markAllRead,
            child: const Text(
              'Read all',
              style: TextStyle(color: shoplyPrimary, fontSize: 12),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<ShopNotification>>(
        future: _notifications,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: shoplyPrimary),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: ShoplyMessage(
                icon: Icons.error_outline,
                title: 'Something went wrong',
                message: 'We could not load your notifications.',
                actionLabel: 'Try Again',
                onAction: () => setState(_load),
              ),
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const ShoplyMessage(
              icon: Icons.notifications_none,
              title: 'No notifications yet',
              message: 'We will let you know when something happens.',
            );
          }
          return RefreshIndicator(
            color: shoplyPrimary,
            onRefresh: () async => setState(_load),
            child: ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: item.isRead ? Colors.white : const Color(0xFFEDEBFD),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: shoplyBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 42,
                        width: 42,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_active_outlined,
                          color: shoplyPrimary,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                color: shoplyInk,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              item.body,
                              style: const TextStyle(
                                color: shoplyMuted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _timeLabel(item.at),
                              style: const TextStyle(
                                color: shoplyMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!item.isRead)
                        const CircleAvatar(
                          radius: 4,
                          backgroundColor: shoplyAccent,
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
