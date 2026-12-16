import 'dart:typed_data';

enum LogoProblem { tooLarge, unsupportedType, unreadable }

const int maxLogoBytes = 1024 * 1024;
const int maxLogoSide = 2048;

/// Checks the content, not the file name. SVG is refused because it can carry
/// scripts. Storage must repeat these checks on the server.
LogoProblem? checkLogo(Uint8List bytes) {
  if (bytes.length > maxLogoBytes) return LogoProblem.tooLarge;

  bool startsWith(List<int> signature, [int offset = 0]) {
    if (bytes.length < offset + signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[offset + i] != signature[i]) return false;
    }
    return true;
  }

  final png = startsWith([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  final jpeg = startsWith([0xFF, 0xD8, 0xFF]);
  final webp =
      startsWith([0x52, 0x49, 0x46, 0x46]) &&
      startsWith([0x57, 0x45, 0x42, 0x50], 8);
  return png || jpeg || webp ? null : LogoProblem.unsupportedType;
}

/// Lets the administrator choose an image. Returns `null` when cancelled.
abstract interface class LogoPicker {
  Future<Uint8List?> pick();
}
