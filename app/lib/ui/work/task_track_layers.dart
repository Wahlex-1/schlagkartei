import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../auth/auth_controller.dart';
import '../../map/position_layer.dart';
import '../../work/gps_assignment.dart';
import '../../work/task_tracks.dart';
import '../../work/work_master.dart';

/// Track lines of a task while its work map is open (ADR-087).
final taskTracksProvider = StreamProvider.autoDispose.family<List<TaskTrackLine>, String>((
  ref,
  taskId,
) {
  final services = ref.watch(servicesProvider);
  if (services == null) return Stream.value(const []);
  return TaskTracksPoller(api: services.taskTracks, taskId: taskId, db: services.db).watch();
});

/// Whether the work map shows the track lines (ADR-087): on unless switched
/// off on this device in the menu of the running work.
final showTracksProvider = NotifierProvider<ShowTracks, bool>(ShowTracks.new);

class ShowTracks extends Notifier<bool> {
  static const key = 'show_tracks';

  @override
  bool build() {
    final db = ref.watch(servicesProvider)?.db;
    db?.keyValue(key).then((v) {
      if (v == 'false') state = false;
    });
    return true;
  }

  Future<void> set({required bool show}) async {
    state = show;
    await ref.read(servicesProvider)?.db?.setKeyValue(key, show ? null : 'false');
  }
}

/// Colours of the others, apart from blue (own), the progress colours and the
/// red of blocked areas, and clearly visible on the aerial photo.
const _others = [
  Color(0xFFE040FB),
  Color(0xFF00E5FF),
  Color(0xFFFF6D00),
  Color(0xFFFFFFFF),
  Color(0xFF7C4DFF),
  Color(0xFFF06292),
];

/// Same colour for a person on every device.
Color trackColor(String userId, String? me) {
  if (userId == me) return positionColor;
  final hash = userId.codeUnits.fold(0, (h, c) => (h * 31 + c) & 0x7fffffff);
  return _others[hash % _others.length];
}

IconData trackIcon(MachineKind? machine, MachineKind? implement) {
  if (machine == MachineKind.sprayer || implement == MachineKind.sprayer) {
    return Icons.water_drop;
  }
  return switch (machine) {
    null => Icons.directions_walk,
    MachineKind.vehicle => Icons.local_shipping,
    MachineKind.harvester => Icons.grass,
    MachineKind.tractor || MachineKind.implement || MachineKind.other => Icons.agriculture,
    MachineKind.sprayer => Icons.water_drop,
  };
}

/// Points split at the pauses, so no line jumps across a break.
List<List<TrackPoint>> splitAtPauses(List<TrackPoint> points, List<(DateTime, DateTime)> pauses) {
  final out = <List<TrackPoint>>[];
  var current = <TrackPoint>[];
  var pause = 0;
  for (final p in points) {
    var crossed = false;
    while (pause < pauses.length && !p.ts.isBefore(pauses[pause].$2)) {
      pause++;
      crossed = true;
    }
    if (crossed && current.isNotEmpty) {
      out.add(current);
      current = [];
    }
    current.add(p);
  }
  if (current.isNotEmpty) out.add(current);
  return out;
}

/// The lines of the task, the own running line on top, and where the others
/// are right now with their machine and first name.
List<Widget> taskTrackLayers({
  required List<TaskTrackLine> lines,
  required List<List<TrackPoint>> own,
  required String? me,
  required String? ownSessionId,
}) {
  final others = [
    for (final l in lines)
      if (ownSessionId == null || !l.isLiveWork(ownSessionId)) l,
  ];
  return [
    IgnorePointer(
      child: PolylineLayer(
        polylines: [
          for (final l in others)
            if (l.points.length > 1)
              Polyline(
                points: [for (final (lat, lon) in l.points) LatLng(lat, lon)],
                color: trackColor(l.userId, me).withValues(alpha: l.live && !l.paused ? 0.95 : 0.6),
                strokeWidth: l.live ? 4 : 3,
                borderColor: Colors.black38,
                borderStrokeWidth: 1,
              ),
          for (final part in own)
            if (part.length > 1)
              Polyline(
                points: [for (final p in part) LatLng(p.lat, p.lon)],
                color: positionColor,
                strokeWidth: 4,
                borderColor: Colors.white70,
                borderStrokeWidth: 1,
              ),
        ],
      ),
    ),
    IgnorePointer(
      child: MarkerLayer(
        markers: [
          for (final l in others)
            if (l.live && l.points.isNotEmpty)
              Marker(
                point: LatLng(l.points.last.$1, l.points.last.$2),
                width: 34,
                height: 34,
                child: _Worker(line: l, color: trackColor(l.userId, me)),
              ),
        ],
      ),
    ),
  ];
}

class _Worker extends StatelessWidget {
  const _Worker({required this.line, required this.color});

  final TaskTrackLine line;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final dark = color.computeLuminance() > 0.6;
    return Opacity(
      opacity: line.paused ? 0.6 : 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: dark ? Colors.black54 : Colors.white, width: 2),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4)],
            ),
            child: Icon(
              line.paused ? Icons.pause : trackIcon(line.machineKind, line.implementKind),
              size: 20,
              color: dark ? Colors.black87 : Colors.white,
            ),
          ),
          if (line.name.isNotEmpty)
            Positioned(
              top: 36,
              left: -40,
              right: -40,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    line.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
