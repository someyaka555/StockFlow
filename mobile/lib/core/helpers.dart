import 'package:flutter/services.dart';

class Helpers {
  static String formatNumber(dynamic value, {bool allowDecimal = false}) {
    if (value == null) return '0';
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed == null) return '0';
      value = parsed;
    }
    
    double doubleValue = (value as num).toDouble();
    
    if (allowDecimal && doubleValue % 1 != 0) {
      String str = doubleValue.toStringAsFixed(2);
      if (str.endsWith('.00')) str = str.substring(0, str.length - 3);
      List<String> parts = str.split('.');
      String integerPart = parts[0].replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
      return '$integerPart,${parts[1]}';
    } else {
      String str = doubleValue.toStringAsFixed(0);
      return str.replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
    }
  }

  static double parseNumber(String text) {
    if (text.isEmpty) return 0.0;
    // Hapus titik ribuan dulu, baru ubah koma desimal menjadi titik
    String cleanText = text.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(cleanText) ?? 0.0;
  }
}

class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue.copyWith(text: '');
    final String newText = newValue.text.replaceAll('.', '');
    final double? value = double.tryParse(newText);
    if (value == null) return oldValue;

    final String formatted = Helpers.formatNumber(value);
    
    int selectionIndex = newValue.selection.end;
    int dotCountBefore = 0;
    for (int i = 0; i < selectionIndex && i < newValue.text.length; i++) {
      if (newValue.text[i] == '.') dotCountBefore++;
    }
    
    int newDotCount = 0;
    int finalSelection = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (i - newDotCount == selectionIndex - dotCountBefore) {
        finalSelection = i;
      }
      if (formatted[i] == '.') newDotCount++;
    }
    if (finalSelection == 0 && formatted.isNotEmpty) finalSelection = formatted.length;

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: finalSelection),
    );
  }
}

class DecimalFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue.copyWith(text: '');
    
    final String newText = newValue.text;
    // Hanya izinkan angka, titik, dan koma
    final RegExp reg = RegExp(r'^\d*[\.,]?\d*$');
    if (!reg.hasMatch(newText)) return oldValue;

    // Jangan format ribuan saat mengetik desimal, biarkan user mengetik bebas
    return newValue;
  }
}