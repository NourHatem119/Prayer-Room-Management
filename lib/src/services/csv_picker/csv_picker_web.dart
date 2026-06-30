import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'picked_csv.dart';

export 'picked_csv.dart';

/// Web implementation: synthesizes a hidden `<input type="file">`, prompts the
/// browser file chooser, and reads the selected file's text via FileReader.
Future<PickedCsv?> pickCsvFile() {
  final completer = Completer<PickedCsv?>();

  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.csv,text/csv';

  input.onchange = (web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0)!;
    final reader = web.FileReader();

    reader.onload = (web.Event _) {
      final result = reader.result;
      final text = result.isA<JSString>() ? (result as JSString).toDart : '';
      if (!completer.isCompleted) {
        completer.complete(PickedCsv(name: file.name, content: text));
      }
    }.toJS;

    reader.onerror = (web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }.toJS;

    reader.readAsText(file);
  }.toJS;

  // Some browsers require the element to be connected for `.click()` to work.
  input.style.display = 'none';
  web.document.body?.append(input as web.Node);
  input.click();

  // Clean up after the dialog resolves.
  completer.future.whenComplete(() => input.remove());

  return completer.future;
}
