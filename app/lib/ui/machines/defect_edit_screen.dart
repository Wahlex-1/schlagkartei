import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../alerts/photo_store.dart';
import '../../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../machines/machine_upkeep.dart';
import '../alerts/alert_texts.dart';
import '../alerts/photo_picker.dart';
import '../messages.dart';
import '../widgets/app_page.dart';
import '../widgets/discard_guard.dart';
import '../widgets/form_blocks.dart';
import '../widgets/readable.dart';
import '../work/work_session_texts.dart';

/// Reports a defect with description and photos; works offline (ADR-039).
class DefectEditScreen extends ConsumerStatefulWidget {
  const DefectEditScreen({required this.machineId, super.key});

  final String machineId;

  @override
  ConsumerState<DefectEditScreen> createState() => _DefectEditScreenState();
}

class _DefectEditScreenState extends ConsumerState<DefectEditScreen> {
  final _text = TextEditingController();
  var _photos = <PreparedPhoto>[];
  var _busy = false;
  var _submitted = false;
  var _done = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final text = _text.text.trim();
    final services = ref.read(servicesProvider);
    if (text.isEmpty || services == null) return;
    final l10n = AppLocalizations.of(context);
    final defect = MachineBookings(userId: services.session.user.id)
        .create(widget.machineId, MachineEventKind.defect, text: text);
    setState(() => _busy = true);
    try {
      await services.machineUpkeep.record(defect, photos: _photos);
      if (!mounted) return;
      showSnack(context, l10n.machineDefectSaved);
      setState(() => _done = true);
      context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, alertErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final machine = ref
        .watch(machinesProvider)
        .value
        ?.where((m) => m.id == widget.machineId)
        .firstOrNull;
    return DiscardGuard(
      dirty: !_done && (_text.text.trim().isNotEmpty || _photos.isNotEmpty),
      child: Scaffold(
        appBar: PageBar(
          title: Text(l10n.machineDefectReport),
          // On a phone the button is at the bottom, in reach of the thumb.
          actions: [
            if (Readable.isWide(context))
              SaveAction(label: l10n.save, onPressed: _busy ? null : _save),
          ],
        ),
        body: FormBody(
          bottom: Readable.isWide(context)
              ? null
              : FilledButton.icon(
                  icon: const Icon(Icons.save),
                  label: Text(l10n.save),
                  onPressed: _busy ? null : _save,
                ),
          children: [
            FormSection(
              title: machine?.name,
              children: [
                TextField(
                  controller: _text,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 8,
                  decoration: InputDecoration(
                    labelText: l10n.machineDefectText,
                    hintText: l10n.machineDefectTextHint,
                    errorText: _submitted && _text.text.trim().isEmpty
                        ? l10n.machineDefectTextMissing
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
            FormSection(
              title: l10n.alertPhotos,
              children: [
                PhotoPicker(
                  photos: _photos,
                  enabled: !_busy,
                  onChanged: (photos) => setState(() => _photos = photos),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
