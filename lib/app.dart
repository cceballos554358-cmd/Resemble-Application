import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/costume_provider.dart';
import 'providers/inventory_provider.dart';
import 'providers/message_provider.dart';
import 'providers/onboarding_provider.dart';
import 'providers/reservation_provider.dart';
import 'providers/store_settings_provider.dart';
import 'services/expiry_monitor_service.dart';
import 'services/local_notification_service.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';
import 'providers/theme_provider.dart';
import 'views/authentication/login_view.dart';
import 'views/authentication/registration_view.dart';
import 'views/business_owner/business_main_shell.dart';
import 'views/customer/customer_main_shell.dart';
import 'views/onboarding/onboarding_view.dart';

class ResembleApp extends StatelessWidget {
  const ResembleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final preference = ThemePreference();
            preference.load();
            return preference;
          },
        ),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CostumeProvider()),
        ChangeNotifierProvider(create: (_) => ReservationProvider()),
        ChangeNotifierProvider(create: (_) => StoreSettingsProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => MessageProvider()),
        ChangeNotifierProvider(create: (_) => OnboardingProvider()),
      ],
      child: Consumer<ThemePreference>(
        builder: (context, themePreference, _) => MaterialApp(
          title: 'Resemble',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themePreference.themeMode,
          home: const AppLifecycleCoordinator(child: RootGate()),
          routes: {
            AppRoutes.onboarding: (_) => const OnboardingView(),
            AppRoutes.login: (_) => const LoginView(),
            AppRoutes.register: (_) => const RegistrationView(),
            AppRoutes.businessDashboard: (_) => const BusinessMainShell(),
          },
        ),
      ),
    );
  }
}

class AppLifecycleCoordinator extends StatefulWidget {
  final Widget child;

  const AppLifecycleCoordinator({super.key, required this.child});

  @override
  State<AppLifecycleCoordinator> createState() =>
      _AppLifecycleCoordinatorState();
}

class _AppLifecycleCoordinatorState extends State<AppLifecycleCoordinator>
    with WidgetsBindingObserver {
  final ExpiryMonitorService _expiryMonitor = ExpiryMonitorService();
  String? _lastUserId;
  String? _lastBusinessId;
  bool? _lastOwnerState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _expiryMonitor.startPeriodicChecks(
      getUserId: () => context.read<AuthProvider>().currentUser?.userId,
      getBusinessId: () {
        final auth = context.read<AuthProvider>();
        return auth.currentBusiness?.businessId ??
            (auth.currentUser == null
                ? null
                : 'biz_${auth.currentUser!.userId}');
      },
      isBusinessOwner: () => context.read<AuthProvider>().isBusinessOwner,
      getSettings: () => context.read<StoreSettingsProvider>().settings,
    );
    unawaited(_initializeNotifications());
  }

  Future<void> _initializeNotifications() async {
    await LocalNotificationService.instance.init();
    if (mounted) await _runExpiryCheck();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final userId = auth.currentUser?.userId;
    final businessId = auth.currentBusiness?.businessId;
    if (_lastUserId != userId ||
        _lastBusinessId != businessId ||
        _lastOwnerState != auth.isBusinessOwner) {
      _lastUserId = userId;
      _lastBusinessId = businessId;
      _lastOwnerState = auth.isBusinessOwner;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_runExpiryCheck());
      });
    }
  }

  Future<void> _runExpiryCheck() async {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return;
    final businessId = auth.currentBusiness?.businessId ?? 'biz_${user.userId}';
    await _expiryMonitor.runCheck(
      userId: user.userId,
      businessId: businessId,
      isBusinessOwner: auth.isBusinessOwner,
      settings: context.read<StoreSettingsProvider>().settings,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_runExpiryCheck());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiryMonitor.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final onboarding = Provider.of<OnboardingProvider>(context);
    if (onboarding.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!onboarding.hasCompleted) {
      return OnboardingView(onFinished: () => onboarding.complete());
    }

    final auth = Provider.of<AuthProvider>(context);
    final homeKey = ValueKey(
      '${auth.currentAccountId ?? 'guest'}-${auth.isBusinessOwner ? 'business' : 'customer'}',
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final scaleAnimation = Tween<double>(begin: 0.92, end: 1).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
            reverseCurve: Curves.easeInCubic,
          ),
        );

        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: scaleAnimation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
        );
      },
      child: auth.isBusinessOwner
          ? BusinessMainShell(key: homeKey)
          : CustomerMainShell(key: homeKey),
    );
  }
}
