import 'package:flutter/services.dart';

String digitsOnly(String value) => value.replaceAll(RegExp(r'\D'), '');

/// Last 10 digits of an Indian mobile, without the 91 country code.
String localMobileDigits(String value) {
  var text = value.trim();
  // The dialer shows "+91 …". That country code must not be treated as part of
  // the mobile digits while the number is still being typed.
  if (text.contains('+91')) {
    text = text.replaceFirst(RegExp(r'.*\+91\s*'), '');
  } else if (RegExp(r'^91[\s-]+\d').hasMatch(text)) {
    text = text.replaceFirst(RegExp(r'^91[\s-]+'), '');
  }
  var digits = digitsOnly(text);
  if (digits.startsWith('91') && digits.length > 10) {
    digits = digits.substring(digits.length - 10);
  }
  if (digits.length > 10) digits = digits.substring(0, 10);
  return digits;
}

/// Keeps pasted or typed values as a centered `+91 …` Indian mobile.
class IndianMobileInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final display = formatIndianMobile(newValue.text);
    return TextEditingValue(
      text: display,
      selection: TextSelection.collapsed(offset: display.length),
    );
  }
}

bool isCompleteMobile(String digits) => localMobileDigits(digits).length == 10;

/// `9845022118` becomes `+91 98450 22118`.
String formatIndianMobile(String digits) {
  final local = localMobileDigits(digits);
  if (local.isEmpty) return '';
  final head = local.length <= 5 ? local : local.substring(0, 5);
  final tail = local.length <= 5 ? '' : local.substring(5);
  if (tail.isEmpty) return '+91 $head';
  return '+91 $head $tail';
}
