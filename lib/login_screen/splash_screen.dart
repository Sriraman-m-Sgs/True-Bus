import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/login_screen/onboarding_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _logoPassController;
  late final AnimationController _nameRevealController;

  // 1. Bus logo passes across from left to right (relaxed, slower pace)
  late final Animation<Offset> _logoSlideAnimation;
  late final Animation<double> _logoFadeAnimation;

  // 2. Name logo reveals cleanly once bus logo pass completes
  late final Animation<double> _nameRevealAnimation;
  late final Animation<double> _nameScaleAnimation;
  late final Animation<double> _nameFadeAnimation;

  Timer? _revealTimer;
  Timer? _navigationTimer;
  Future<bool>? _restoreSessionFuture;
  bool? _restoredSessionResult;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    // 1. Bus logo passes across from left to right (1200ms)
    _logoPassController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoSlideAnimation =
        Tween<Offset>(
          begin: const Offset(-1.0, 0.0), // Smooth pass from left to right
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _logoPassController,
            curve: Curves.easeOutCubic,
          ),
        );

    _logoFadeAnimation = CurvedAnimation(
      parent: _logoPassController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeIn),
    );

    // 2. Name logo reveals once the logo pass completes (1050ms)
    _nameRevealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );

    _nameRevealAnimation = CurvedAnimation(
      parent: _nameRevealController,
      curve: Curves.easeOutCubic,
    );

    _nameScaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _nameRevealController, curve: Curves.easeOutBack),
    );

    _nameFadeAnimation = CurvedAnimation(
      parent: _nameRevealController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeIn),
    );

    _startSequence();
  }

  void _navigateFromSplash(bool hasValidSession, AuthProvider authProvider) {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;
    try {
      final wishlistProvider = context.read<WishlistProvider>();
      if (hasValidSession && authProvider.isAuthenticated) {
        if (authProvider.selectedRole == UserRole.owner) {
          wishlistProvider.clearSessionState();
        } else {
          unawaited(wishlistProvider.fetchWishlistIds(forceRefresh: true));
        }
      } else {
        wishlistProvider.clearSessionState();
      }
    } catch (_) {}
    final Widget destination = (hasValidSession && authProvider.isAuthenticated)
        ? (authProvider.selectedRole == UserRole.owner
            ? const OwnerHomeScreen()
            : const HomeScreen())
        : const OnboardingScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Future<bool> _ensureRestoreSessionStarted(AuthProvider authProvider) {
    return _restoreSessionFuture ??= authProvider.restoreSession().then((value) {
      _restoredSessionResult = value;
      return value;
    });
  }

  void _startSequence() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _ensureRestoreSessionStarted(context.read<AuthProvider>());
      }
    });

    // 1. Bus logo starts passing from left to right
    _logoPassController.forward();

    // 2. Once the logo pass is completed, trigger the name logo reveal with glow
    _revealTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        _nameRevealController.forward();
      }
    });

    // 3. Smooth transition after reveal holds nicely (3450ms)
    _navigationTimer = Timer(const Duration(milliseconds: 3450), () async {
      if (!mounted || _hasNavigated) return;
      final authProvider = context.read<AuthProvider>();
      final cachedResult = _restoredSessionResult;
      if (cachedResult != null) {
        _navigateFromSplash(cachedResult, authProvider);
        return;
      }
      final bool hasValidSession =
          await _ensureRestoreSessionStarted(authProvider);
      _navigateFromSplash(hasValidSession, authProvider);
    });
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    _navigationTimer?.cancel();
    _logoPassController.dispose();
    _nameRevealController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
    );

    final double logoHeight = (84.0).h;
    final double textHeight = (80.0).h;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. Bus Logo: Passes cleanly across from left to right first
            SlideTransition(
              position: _logoSlideAnimation,
              child: FadeTransition(
                opacity: _logoFadeAnimation,
                child: Image.asset(
                  'Assets/loginscreen_Assets/logo_icon.png',
                  height: logoHeight,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            // 2. Name Logo: Reveals cleanly once bus logo pass completes (glow removed)
            SizeTransition(
              sizeFactor: _nameRevealAnimation,
              axis: Axis.horizontal,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: (12).w),
                  ScaleTransition(
                    scale: _nameScaleAnimation,
                    child: FadeTransition(
                      opacity: _nameFadeAnimation,
                      child: Image.asset(
                        'Assets/loginscreen_Assets/logo_with_name.png',
                        height: textHeight,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
