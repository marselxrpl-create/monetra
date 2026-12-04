import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../state/settings_provider.dart';

/// Full-screen PIN lock. Verifies locally against the stored hash.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen>
    with SingleTickerProviderStateMixin {
  static const int _maxDigits = 6;

  String _entered = '';
  String? _error;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  void _onDigit(String digit) {
    if (_entered.length >= _maxDigits) return;
    setState(() {
      _entered += digit;
      _error = null;
    });
    if (_entered.length >= 4) {
      final SettingsProvider settings = context.read<SettingsProvider>();
      if (settings.verifyPin(_entered)) {
        widget.onUnlocked();
        return;
      }
      if (_entered.length == _maxDigits) {
        _shake.forward(from: 0);
        setState(() {
          _error = 'PIN salah, coba lagi.';
          _entered = '';
        });
      }
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _error = null;
    });
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.balanceGradient),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              const Spacer(),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  gradient: AppColors.emeraldGradient,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: AppColors.darkNavy,
                  size: 34,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Monetra terkunci',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Masukkan PIN untuk melanjutkan',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.white.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 28),
              AnimatedBuilder(
                animation: _shake,
                builder: (BuildContext context, Widget? child) {
                  final double offset =
                      (_shake.isAnimating ? (1 - _shake.value) * 10 : 0) *
                      ((_shake.value * 6).floor().isEven ? 1 : -1);
                  return Transform.translate(
                    offset: Offset(offset, 0),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(_maxDigits, (int index) {
                    final bool filled = index < _entered.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: filled ? 14 : 12,
                      height: filled ? 14 : 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? AppColors.emerald
                            : AppColors.white.withValues(alpha: 0.22),
                      ),
                    );
                  }),
                ),
              ),
              SizedBox(
                height: 44,
                child: Center(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: _error == null ? 0 : 1,
                    child: Text(
                      _error ?? '',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ),
              ),
              _Keypad(onDigit: _onDigit, onBackspace: _onBackspace),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  'PIN hanya tersimpan di perangkat ini',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onDigit, required this.onBackspace});

  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    Widget key({required Widget child, VoidCallback? onTap, Color? color}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Material(
            color: color ?? AppColors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: SizedBox(height: 62, child: Center(child: child)),
            ),
          ),
        ),
      );
    }

    final TextStyle digitStyle = theme.textTheme.headlineSmall!.copyWith(
      color: AppColors.white,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        children: <Widget>[
          for (final List<String> row in <List<String>>[
            <String>['1', '2', '3'],
            <String>['4', '5', '6'],
            <String>['7', '8', '9'],
          ])
            Row(
              children: row
                  .map(
                    (String digit) => key(
                      onTap: () => onDigit(digit),
                      child: Text(digit, style: digitStyle),
                    ),
                  )
                  .toList(),
            ),
          Row(
            children: <Widget>[
              const Expanded(child: SizedBox()),
              key(
                onTap: () => onDigit('0'),
                child: Text('0', style: digitStyle),
              ),
              key(
                onTap: onBackspace,
                child: const Icon(
                  Icons.backspace_rounded,
                  color: AppColors.lightEmerald,
                  size: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
