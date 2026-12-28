String amaiaPhone(String phone) {
  final trimmed = phone.trim();
  if (trimmed.startsWith('+')) return '+${_digits(trimmed)}';
  final digits = _digits(trimmed);
  if (digits.length == 11 && digits.startsWith('56')) return '+$digits';
  return '+56$digits';
}

String _digits(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');
