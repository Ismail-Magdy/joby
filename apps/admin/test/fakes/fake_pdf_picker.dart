import 'dart:typed_data';

import 'package:joby_admin/features/jobs/domain/pdf_import.dart';

/// Chooses a fixed file, or cancels when [file] is `null`.
class FakePdfPicker implements PdfPicker {
  FakePdfPicker(this.file);

  final PickedPdf? file;

  @override
  Future<PickedPdf?> pick() async => file;
}

PickedPdf samplePdf([String name = 'jobs.pdf']) => PickedPdf(
  name,
  Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34]),
);
