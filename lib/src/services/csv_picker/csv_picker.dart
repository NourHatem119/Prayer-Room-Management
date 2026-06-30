// Picks a CSV file using the platform-appropriate implementation. The admin
// dashboard targets web, where file selection goes through the browser; the
// non-web stub keeps the desktop display build compiling (it never picks files).
//
// Callers import this file and call `pickCsvFile()`, which resolves to the web
// or stub implementation below. Both also export the [PickedCsv] model.
export 'csv_picker_stub.dart'
    if (dart.library.js_interop) 'csv_picker_web.dart';
