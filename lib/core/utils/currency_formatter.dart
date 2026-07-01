import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.selection.baseOffset == 0) {
      return newValue;
    }

    // Hanya ambil karakter angka
    String cleanString = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanString.isEmpty) {
      return newValue.copyWith(
        text: '',
        selection: const TextSelection.collapsed(offset: 0),
      );
    }

    int value = int.parse(cleanString);
    final formatter = NumberFormat.decimalPattern('id');
    String newText = formatter.format(value);

    return newValue.copyWith(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}

class CurrencyUtils {
  static final _formatter = NumberFormat.decimalPattern('id');

  // Format integer ke format ribuan (misal: 50000 -> "50.000")
  static String formatRibuan(int number) {
    return _formatter.format(number);
  }

  // Format integer ke format Rupiah lengkap (misal: 50000 -> "Rp 50.000")
  static String formatRupiah(int number) {
    return 'Rp ${_formatter.format(number)}';
  }

  // Parse format ribuan kembali ke integer (misal: "50.000" -> 50000)
  static int parseRibuan(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(clean) ?? 0;
  }
}
