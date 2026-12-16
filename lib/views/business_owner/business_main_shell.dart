import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/message_provider.dart';
import '../../providers/store_settings_provider.dart';
import '../../services/local_notification_service.dart';
import '../../theme/colors.dart';
import 'business_messages_view.dart';
import 'dashboard_view.dart';
import 'inventory_view.dart';
import 'reservations_view.dart';
import 'reports_view.dart';
import '../shared/widgets/smooth_tab_view.dart';

class BusinessMainShell extends StatefulWidget {
  const BusinessMainShell({super.key});

  @override
  State<BusinessMainShell> createState() => _BusinessMainShellState();
}

class _BusinessMainShellState extends State<BusinessMainShell> {
  int _currentIndex = 0;
  final Set<String> _deliveredNotificationIds = {};
  bool _isNotificationCardDismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final bizId =
          auth.currentBusiness?.businessId ?? 'biz_${auth.currentUser?.userId}';
      Provider.of<InventoryProvider>(
        context,
        listen: false,
      ).bindBusiness(bizId);
      Provider.of<StoreSettingsProvider>(
        context,
        listen: false,
      ).bindBusiness(bizId);
      Provider.of<MessageProvider>(context, listen: false).bindBusiness(bizId);
    });
  }

  void _onTabChange(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final inventoryProv = Provider.of<InventoryProvider>(context);
    final messageProv = Provider.of<MessageProvider>(context);
    final ownerId = auth.currentUser?.userId ?? '';
    final unreadMessages = messageProv.unreadCountFor(ownerId);
    final pendingBookings = inventoryProv.pendingReservations.length;
    final List<Map<String, String>> ownerNotifications = [
      for (final booking in inventoryProv.businessReservations)
        for (final notification in booking.inAppNotifications)
          if (notification['targetRole'] == 'businessOwner' &&
              notification['isRead'] != true)
            {
              'reservationId': booking.reservationId,
              'notificationId':
                  notification['notificationId']?.toString() ??
                  '${booking.reservationId}_${notification['createdAt']}',
              'title': notification['title']?.toString() ?? 'Booking update',
              'message': notification['message']?.toString() ?? '',
            },
    ];
    for (final notification in ownerNotifications) {
      final notificationId = notification['notificationId']!;
      if (_deliveredNotificationIds.add(notificationId)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_isNotificationCardDismissed) {
            setState(() => _isNotificationCardDismissed = false);
          }
          LocalNotificationService.instance.showImmediateAlert(
            id: notificationId.hashCode & 0x7FFFFFFF,
            title: notification['title']!,
            body: notification['message']!,
          );
        });
      }
    }

    Widget badgeIcon(IconData icon, int unreadCount) {
      return Badge(
        isLabelVisible: unreadCount > 0,
        label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
        child: Icon(icon),
      );
    }

    final List<Widget> screens = [
      DashboardView(onTabChange: _onTabChange),
      const InventoryView(),
      const ReservationsView(),
      const BusinessMessagesView(),
      const ReportsView(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          SmoothTabView(
            index: _currentIndex,
            onPageChanged: _onTabChange,
            children: screens,
          ),
          if (ownerNotifications.isNotEmpty && !_isNotificationCardDismissed)
            Positioned(
              left: 12,
              right: 12,
              bottom: 8,
              child: SafeArea(
                top: false,
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: Text(ownerNotifications.last['title']!),
                    subtitle: Text(
                      ownerNotifications.last['message']!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      tooltip: 'Dismiss notification card',
                      onPressed: () =>
                          setState(() => _isNotificationCardDismissed = true),
                      icon: const Icon(Icons.close),
                    ),
                    onTap: () async {
                      final grouped = <String, Set<String>>{};
                      for (final notification in ownerNotifications) {
                        grouped
                            .putIfAbsent(
                              notification['reservationId']!,
                              () => <String>{},
                            )
                            .add(notification['notificationId']!);
                      }
                      try {
                        for (final entry in grouped.entries) {
                          await inventoryProv.markOwnerNotificationsRead(
                            reservationId: entry.key,
                            notificationIds: entry.value,
                          );
                        }
                        if (!context.mounted) return;
                        setState(() {
                          _isNotificationCardDismissed = true;
                          _currentIndex = 2;
                        });
                      } catch (error) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not mark notifications as read: $error',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabChange,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: context.appPalette.primary,
        unselectedItemColor: context.appPalette.textMuted,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            activeIcon: Icon(Icons.inventory_2_rounded),
            label: 'Inventory',
          ),
          BottomNavigationBarItem(
            icon: badgeIcon(
              Icons.assignment_outlined,
              pendingBookings + ownerNotifications.length,
            ),
            activeIcon: badgeIcon(
              Icons.assignment_rounded,
              pendingBookings + ownerNotifications.length,
            ),
            label: 'Reservations',
          ),
          BottomNavigationBarItem(
            icon: badgeIcon(Icons.chat_bubble_outline_rounded, unreadMessages),
            activeIcon: badgeIcon(Icons.chat_bubble_rounded, unreadMessages),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}
