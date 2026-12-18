import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Larger files are refused here and on the server: the PDF is read by an AI
/// service with a free quota.
const int maxPdfBytes = 3 * 1024 * 1024;

/// A text file is only wrapped and sent: keep it to about 60 pages.
const int maxTextBytes = 200 * 1024;

enum PdfProblem { notAPdf, tooLarge }

/// Plain text (`.txt`, `.md`) instead of a PDF.
bool isTextFile(String name) {
  final lower = name.toLowerCase();
  return lower.endsWith('.txt') || lower.endsWith('.md');
}

/// Checks a chosen file by its content: a PDF, or UTF-8 text.
PdfProblem? checkDocument(PickedPdf file) {
  if (!isTextFile(file.name)) return checkPdf(file.bytes);
  if (file.bytes.length > maxTextBytes) return PdfProblem.tooLarge;
  try {
    final text = utf8.decode(file.bytes);
    return text.trim().length < 30 ? PdfProblem.notAPdf : null;
  } on FormatException {
    return PdfProblem.notAPdf;
  }
}

/// Checks the content, not the file name.
PdfProblem? checkPdf(Uint8List bytes) {
  if (bytes.length > maxPdfBytes) return PdfProblem.tooLarge;
  const signature = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
  if (bytes.length < signature.length) return PdfProblem.notAPdf;
  for (var i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) return PdfProblem.notAPdf;
  }
  return null;
}

class PickedPdf {
  const PickedPdf(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

/// Lets the administrator choose a PDF. Returns `null` when cancelled.
abstract interface class PdfPicker {
  Future<PickedPdf?> pick();
}

/// What the import added to the review queue.
class PdfImportResult extends Equatable {
  const PdfImportResult({
    required this.found,
    required this.created,
    required this.duplicates,
    required this.refused,
    required this.leftOut,
  });

  /// Jobs the AI found in the file.
  final int found;

  /// New suggestions now waiting in the review queue.
  final int created;
  final int duplicates;
  final int refused;

  /// Jobs beyond the limit of one import.
  final int leftOut;

  @override
  List<Object?> get props => [found, created, duplicates, refused, leftOut];
}
