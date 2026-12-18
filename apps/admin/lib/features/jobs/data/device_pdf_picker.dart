import 'package:file_selector/file_selector.dart';

import '../domain/pdf_import.dart';

class DevicePdfPicker implements PdfPicker {
  @override
  Future<PickedPdf?> pick() async {
    const type = XTypeGroup(
      label: 'PDF',
      extensions: ['pdf'],
      mimeTypes: ['application/pdf'],
    );
    final file = await openFile(acceptedTypeGroups: [type]);
    if (file == null) return null;
    return PickedPdf(file.name, await file.readAsBytes());
  }
}
