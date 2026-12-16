import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
import '../../providers/reservation_provider.dart';
import 'bookings_view.dart';
import 'explore_view.dart';
import 'home_view.dart';
import 'messages_view.dart';
import 'profile_view.dart';
import '../shared/widgets/smooth_tab_view.dart';

class CustomerMainShell extends StatefulWidget {
  const CustomerMainShell({super.key});

  @override
  State<CustomerMainShell> createState() => _CustomerMainShellState();
}

class _CustomerMainShellState extends State<CustomerMainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = Provider.of<AuthProvider>(
        context,
        listen: false,
      ).currentUser?.userId;
      if (userId == null) return;
      Provider.of<MessageProvider>(context, listen: false).bindUser(userId);
      Provider.of<ReservationProvider>(
        context,
        listen: false,
      ).bindCustomer(userId);
    });
  }

  void _onTabChange(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
    });
    if (index == 2) {
      Provider.of<ReservationProvider>(
        context,
        listen: false,
      ).markResponsesSeen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final messageProvider = Provider.of<MessageProvider>(context);
    final reservationProvider = Provider.of<ReservationProvider>(context);
    final unreadMessages = auth.currentUser == null
        ? 0
        : messageProvider.unreadCountFor(auth.currentUser!.userId);
    final unreadBookings = reservationProvider.unreadResponseCount;

    Widget badgeIcon(IconData icon, int unreadCount) {
      return Badge(
        isLabelVisible: unreadCount > 0,
        label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
        child: Icon(icon),
      );
    }

    final List<Widget> screens = [
      HomeView(onTabChange: _onTabChange),
      const ExploreView(),
      const BookingsView(),
      const MessagesView(),
      const ProfileView(),
    ];

    return Scaffold(
      body: SmoothTabView(
        index: _currentIndex,
        onPageChanged: _onTabChange,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabChange,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(
          context,
        ).colorScheme.onSurface.withValues(alpha: 0.72),
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore_rounded),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: badgeIcon(Icons.calendar_month_outlined, unreadBookings),
            activeIcon: badgeIcon(Icons.calendar_month_rounded, unreadBookings),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: badgeIcon(Icons.chat_bubble_outline_rounded, unreadMessages),
            activeIcon: badgeIcon(Icons.chat_bubble_rounded, unreadMessages),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
