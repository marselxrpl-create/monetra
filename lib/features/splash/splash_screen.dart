import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../navigation/root_shell.dart';
import '../../state/settings_provider.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/pin_gate.dart';

/// Animated splash screen shown while the app boots.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _boot();
  }

  Future<void> _boot() async {
    await Future<void>.delayed(const Duration(milliseconds: 2000));
    if (!mounted) return;
    final SettingsProvider settings = context.read<SettingsProvider>();
    final Widget next = settings.onboardingDone
        ? const PinGate(child: RootShell())
        : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<Widget>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, Animation<double> animation, _, Widget child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.7, curve: Curves.easeOut),
    );
    final Animation<double> scale = Tween<double>(begin: 0.82, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 1, curve: Curves.easeOutBack),
      ),
    );

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.balanceGradient),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: -90,
              right: -70,
              child: _glow(AppColors.emerald.withValues(alpha: 0.22), 260),
            ),
            Positioned(
              bottom: -110,
              left: -80,
              child: _glow(AppColors.lightEmerald.withValues(alpha: 0.12), 300),
            ),
            Center(
              child: FadeTransition(
                opacity: fade,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ScaleTransition(scale: scale, child: const _Logo()),
                    const SizedBox(height: 26),
                    Text(
                      'Monetra',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Kelola Uang, Wujudkan Tujuan.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.lightEmerald,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 56,
              child: FadeTransition(
                opacity: fade,
                child: Column(
                  children: <Widget>[
                    const SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Data tersimpan di perangkat ini',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.lightEmerald.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glow(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        gradient: AppColors.emeraldGradient,
        borderRadius: BorderRadius.circular(30),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.45),
            blurRadius: 34,
            spreadRadius: 2,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: const Icon(
        Icons.account_balance_wallet_rounded,
        size: 52,
        color: AppColors.darkNavy,
      ),
    );
  }
}
