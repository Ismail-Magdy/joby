import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../domain/logo.dart';

class DeviceLogoPicker implements LogoPicker {
  @override
  Future<Uint8List?> pick() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    return file?.readAsBytes();
  }
}
