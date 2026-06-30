// Enables "kiosk mode" for the display client using the platform-appropriate
// implementation. Desktop uses window_manager for borderless fullscreen; web
// uses the browser, so it only engages the wake lock. Conditional export keeps
// the dart:io-based window_manager out of the web build.
export 'kiosk_desktop.dart' if (dart.library.js_interop) 'kiosk_web.dart';
