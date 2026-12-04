import 'package:flutter/services.dart';

import 'money.dart';

/// Formats amount fields with Indonesian thousand separators while typing.
class ThousandsInputFormatter extends TextInputFormatter {
  const ThousandsInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > 12) {
      digits = digits.substring(0, 12);
    }
    final int value = int.tryParse(digits) ?? 0;
    if (value > Money.maxInput) {
      digits = Money.maxInput.toString();
    }
    final String text = Money.group(int.tryParse(digits) ?? 0);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
