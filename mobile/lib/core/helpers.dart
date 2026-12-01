import 'package:flutter/services.dart';

class Helpers {
  // Format angka menjadi ribuan (misal 1000 -> 1.000)
  static String formatNumber(dynamic value, {bool allowDecimal = false}) {
    if (value == null) return '0';
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed == null) return '0';
      value = parsed;
    }
    
    double doubleValue = (value as num).toDouble();
    
    if (allowDecimal && doubleValue % 1 != 0) {
      // Jika desimal, format dengan koma
      String str = doubleValue.toStringAsFixed(2); // max 2 desimal
      if (str.endsWith('.00')) str = str.substring(0, str.length - 3);
      List<String> parts = str.split('.');
      String integerPart = parts[0].replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
      return '$integerPart,${parts[1]}';
    } else {
      // Jika bulat, format ribuan biasa
      String str = doubleValue.toStringAsFixed(0);
      return str.replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
    }
  }

  // Membersihkan titik dari string (misal 1.000 -> 1000)
  static double parseNumber(String text) {
    if (text.isEmpty) return 0.0;
    // Ganti koma desimal dengan titik untuk parsing
    String cleanText = text.replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(cleanText) ?? 0.0;
  }
}

// Class untuk membuat input real-time hanya angka dan format ribuan (Bilangan Bulat)
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }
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

// Class untuk input desimal (Kg)
class DecimalFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }
    // Hanya izinkan angka, titik, dan koma
    final String newText = newValue.text;
    final RegExp reg = RegExp(r'^\d*[\.,]?\d*$');
    if (!reg.hasMatch(newText)) return oldValue;

    // Ganti koma dengan titik untuk parsing
    final String cleanText = newText.replaceAll(',', '.');
    final double? value = double.tryParse(cleanText);
    if (value == null) return oldValue;

    // Format bagian depan dengan ribuan, biarkan desimal apa adanya
    String formatted;
    if (newText.contains(',') || newText.contains('.')) {
      String separator = newText.contains(',') ? ',' : '.';
      List<String> parts = newText.split(separator);
      if (parts.length == 2) {
        String intPart = Helpers.formatNumber(double.tryParse(parts[0]) ?? 0);
        formatted = '$intPart$separator${parts[1]}';
      } else {
        formatted = newText;
      }
    } else {
      formatted = Helpers.formatNumber(value);
    }

    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}