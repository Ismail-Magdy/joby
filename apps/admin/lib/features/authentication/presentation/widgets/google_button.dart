/// Google draws its own button and only exists in a browser, so tests and other
/// platforms get an empty stand-in.
library;

export 'google_button_stub.dart'
    if (dart.library.js_interop) 'google_button_web.dart';
