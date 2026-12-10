import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui';

import 'package:web/web.dart' as web;

/// Web: starts a normal browser download.
Future<void> saveFile(Uint8List bytes, String name, String mimeType, {Rect? origin}) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  // Give the browser time to start the download before the URL goes away.
  await Future<void>.delayed(const Duration(seconds: 1));
  web.URL.revokeObjectURL(url);
}

/// Web: opens a document in a new tab, so a PDF shows in the browser's viewer.
Future<void> openFile(Uint8List bytes, String name, String mimeType, {Rect? origin}) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final opened = web.window.open(url, '_blank');
  // Blocked pop-up: download instead.
  if (opened == null) {
    web.URL.revokeObjectURL(url);
    return saveFile(bytes, name, mimeType, origin: origin);
  }
  // The tab keeps its own copy once loaded.
  await Future<void>.delayed(const Duration(minutes: 1));
  web.URL.revokeObjectURL(url);
}
