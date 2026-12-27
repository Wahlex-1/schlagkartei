import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../alerts/alert.dart';
import '../../alerts/photo_store.dart';
import '../../l10n/gen/app_localizations.dart';
import '../messages.dart';
import 'alert_texts.dart';

/// Photos per alert or defect; enough to show the problem, small for private phones.
const maxAlertPhotos = 5;

/// Photos taken or picked for a new alert or defect, with remove buttons.
class PhotoPicker extends StatelessWidget {
  const PhotoPicker({
    required this.photos,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final List<PreparedPhoto> photos;
  final ValueChanged<List<PreparedPhoto>> onChanged;
  final bool enabled;

  Future<void> _add(BuildContext context, ImageSource source) async {
    final l10n = AppLocalizations.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (file == null) return;
      final photo = await preparePhoto(await file.readAsBytes());
      if (photos.any((p) => p.sha256 == photo.sha256)) return;
      onChanged([...photos, photo]);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, alertErrorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in photos)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(p.bytes, width: 96, height: 96, fit: BoxFit.cover),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: IconButton.filledTonal(
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.alertPhotoRemove,
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () => onChanged([...photos]..remove(p)),
                ),
              ),
            ],
          ),
        if (photos.length < maxAlertPhotos) ...[
          if (!kIsWeb)
            OutlinedButton.icon(
              icon: const Icon(Icons.photo_camera),
              label: Text(l10n.alertPhotoCamera),
              onPressed: enabled ? () => _add(context, ImageSource.camera) : null,
            ),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l10n.alertPhotoGallery),
            onPressed: enabled ? () => _add(context, ImageSource.gallery) : null,
          ),
        ],
      ],
    );
  }
}

/// Thumbnails of saved photos; a tap shows one full screen.
class PhotoThumbnails extends StatelessWidget {
  const PhotoThumbnails(this.photos, {this.size = 110, super.key});

  final List<AlertPhotoInfo> photos;
  final double size;

  void _show(BuildContext context, AlertPhotoInfo photo) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Stack(
        children: [
          InteractiveViewer(
            maxScale: 6,
            child: Center(child: AlertPhotoView(photo, fit: BoxFit.contain)),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filledTonal(
              tooltip: AppLocalizations.of(context).close,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final p in photos)
        InkWell(
          onTap: () => _show(context, p),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: size, height: size, child: AlertPhotoView(p)),
          ),
        ),
    ],
  );
}
