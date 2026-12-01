import 'package:flutter/material.dart';

import '../../plots/plot.dart';
import '../../plots/plot_group.dart';
import 'plot_map_picker.dart';

/// Multi-selection of plots on the map or in the list; [groups] are offered as
/// shortcuts (ADR-027, ADR-053). Returns the chosen plot ids in list order, or
/// null if cancelled.
Future<List<String>?> showPlotPicker(
  BuildContext context, {
  required List<PlotInfo> plots,
  required List<String> selected,
  List<PlotGroupInfo> groups = const [],
  String? title,
  bool fertiliserAreas = false,
}) => showPlotMapPicker(
  context,
  plots: plots,
  selected: selected,
  groups: groups,
  title: title,
  fertiliserAreas: fertiliserAreas,
);
