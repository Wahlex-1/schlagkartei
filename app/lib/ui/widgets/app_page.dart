import 'package:flutter/material.dart';

import '../theme.dart';
import 'readable.dart';

/// A page after Apple's pattern (ADR-042): a large title that shrinks into the
/// bar on scrolling, actions such as "New" top right, and the grey ground of
/// grouped lists.
class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.body,
    this.actions = const [],
    this.bottom,
    this.grouped = true,
    this.large = true,
    super.key,
  });

  final String title;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;

  /// Grey ground for white blocks; false for maps and full-width content.
  final bool grouped;

  /// False keeps the title small, e.g. over a map that fills the page.
  final bool large;

  /// May hold a [Column] with an [Expanded] list; that list drives the title.
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final background = grouped ? AppTheme.groupedBackground(context) : null;
    if (!large) {
      return Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          title: Text(title),
          actions: [...actions, const SizedBox(width: 4)],
          bottom: bottom,
          backgroundColor: background,
        ),
        body: body,
      );
    }
    return Scaffold(
      backgroundColor: background,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          Builder(
            builder: (context) {
              return Theme(
                data: AppTheme.largeTitle(Theme.of(context)),
                child: SliverAppBar.large(
                  // Apple: a 44 pt bar plus a 52 pt line for the large title.
                  expandedHeight: 112 + (bottom?.preferredSize.height ?? 0),
                  // In line with the content on wide screens; even on both
                  // sides, so the shrunk title stays in the middle.
                  title: Padding(
                    padding: EdgeInsets.symmetric(horizontal: Readable.inset(context)),
                    child: Text(title),
                  ),
                  actions: [...actions, const SizedBox(width: 4)],
                  bottom: bottom,
                  backgroundColor: background,
                ),
              );
            },
          ),
        ],
        // Lists pick up the outer scrolling on every platform, also with a
        // mouse on the web, so the title shrinks there as well.
        body: Builder(
          builder: (context) => PrimaryScrollController(
            controller: PrimaryScrollController.of(context),
            automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
            child: body,
          ),
        ),
      ),
    );
  }
}

/// The "New" button of a page, top right as on Apple devices.
class AddAction extends StatelessWidget {
  const AddAction({required this.tooltip, required this.onPressed, super.key});

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      IconButton(tooltip: tooltip, iconSize: 30, icon: const Icon(Icons.add), onPressed: onPressed);
}
