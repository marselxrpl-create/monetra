import 'package:flutter/material.dart';

import '../utils/money.dart';

/// Text that counts smoothly whenever the amount changes.
class AnimatedAmount extends StatelessWidget {
  const AnimatedAmount({
    super.key,
    required this.value,
    this.style,
    this.hidden = false,
    this.hiddenText = '••••••',
    this.duration = const Duration(milliseconds: 650),
    this.textAlign,
  });

  final int value;
  final TextStyle? style;
  final bool hidden;
  final String hiddenText;
  final Duration duration;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Text(
          hiddenText,
          key: const ValueKey<String>('hidden'),
          style: style,
          textAlign: textAlign,
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double animated, Widget? child) {
        return Text(
          Money.format(animated.round()),
          style: style,
          textAlign: textAlign,
        );
      },
    );
  }
}
