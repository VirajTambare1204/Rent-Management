import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrBillResult {
  final String? consumerNumber;
  final double? payableAmount;
  final String rawText;

  OcrBillResult({
    this.consumerNumber,
    this.payableAmount,
    required this.rawText,
  });
}

class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<OcrBillResult> scanMahavitaranBill(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
    final String fullText = recognizedText.text;

    // 1. Extract 12-digit Mahavitaran Consumer Number
    final consumerRegex = RegExp(r'\b\d{12}\b');
    final consumerMatch = consumerRegex.firstMatch(fullText);
    final String? consumerNumber = consumerMatch?.group(0);

    // 2. Extract Payable Amount
    // First try matching numbers near "Payable", "Total", "Amount", or "Rs."
    double? amount;
    final labeledAmountRegex = RegExp(
      r'(?:payable|total|amount|bill\s*amt|rs\.?|₹)\s*[:\-]?\s*(\d{1,6}(?:,\d{3})*(?:\.\d{1,2})?)',
      caseSensitive: false,
    );
    final labeledMatches = labeledAmountRegex.allMatches(fullText);
    if (labeledMatches.isNotEmpty) {
      // Pick the largest labeled amount (typically the gross/net payable)
      for (final match in labeledMatches) {
        final cleaned = match.group(1)?.replaceAll(',', '');
        final val = double.tryParse(cleaned ?? '');
        if (val != null && (amount == null || val > amount)) {
          amount = val;
        }
      }
    }

    // Fallback: look for decimal currency values (e.g., 1450.00)
    if (amount == null) {
      final decimalRegex = RegExp(r'\b(\d{2,6}\.\d{2})\b');
      for (final match in decimalRegex.allMatches(fullText)) {
        final val = double.tryParse(match.group(1) ?? '');
        if (val != null && (amount == null || val > amount)) {
          amount = val;
        }
      }
    }

    return OcrBillResult(
      consumerNumber: consumerNumber,
      payableAmount: amount,
      rawText: fullText,
    );
  }

  void dispose() {
    _textRecognizer.close();
  }
}