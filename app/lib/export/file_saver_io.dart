import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Mobile: hands the file to the share sheet (mail, files, messenger).
/// [origin] anchors the sheet on tablets.
Future<void> saveFile(Uint8List bytes, String name, String mimeType, {Rect? origin}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType)],
      fileNameOverrides: [name],
      sharePositionOrigin: origin,
    ),
  );
}
