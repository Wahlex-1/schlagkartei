import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';
import 'readable.dart';

/// The frame of a list or detail page (ADR-042, ADR-116). On phones a title
/// after Apple's pattern that shrinks into the bar on scrolling, actions as
/// icons top right. Next to the sidebar title, actions, tabs, filters and
/// content share one edge, and the actions say in words what they do.
class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.body,
    this.actions = const [],
    this.bottom,
    this.fullWidth = false,
    this.large = true,
    this.backTo,
    super.key,
  });

  final String title;

  /// [AddAction] last; [PageAction] or icon buttons before it.
  final List<Widget> actions;

  /// Usually [PageTabs].
  final PreferredSizeWidget? bottom;

  /// For maps and wide tables: starts at the edge of the window.
  final bool fullWidth;

  /// False keeps the title small on phones, for detail pages and maps.
  final bool large;

  /// Where "back" leads when the page was opened by a link, so that nothing
  /// lies below it. `/more` counts on phones only; the sidebar replaces it.
  final String? backTo;

  /// May hold a [Column] with an [Expanded] list; that list drives the title.
  final Widget body;

  @override
  Widget build(BuildContext context) =>
      fullWidth ? Readable.fullWidth(child: Builder(builder: _page)) : _page(context);

  Widget _page(BuildContext context) {
    if (Readable.isWide(context)) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(title: title, actions: actions, backTo: backTo, large: large),
              if (bottom != null) _InColumn(child: bottom!),
              Expanded(child: body),
            ],
          ),
        ),
      );
    }
    final bar = bottom == null
        ? null
        : PreferredSize(
            preferredSize: bottom!.preferredSize,
            child: _InColumn(child: bottom!),
          );
    if (!large) {
      return Scaffold(
        appBar: AppBar(
          leading: _linkBack(context, backTo),
          title: Text(title),
          actions: [...actions, const SizedBox(width: 4)],
          bottom: bar,
        ),
        body: body,
      );
    }
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          Builder(
            builder: (context) {
              return Theme(
                data: AppTheme.largeTitle(Theme.of(context)),
                child: SliverAppBar.large(
                  leading: _linkBack(context, backTo),
                  // Apple: a 44 pt bar plus a 52 pt line for the large title.
                  expandedHeight: 112 + (bottom?.preferredSize.height ?? 0),
                  // In line with the content on wide screens; even on both
                  // sides, so the shrunk title stays in the middle.
                  title: Padding(
                    padding: EdgeInsets.symmetric(horizontal: Readable.inset(context)),
                    child: Text(title),
                  ),
                  actions: [...actions, const SizedBox(width: 4)],
                  bottom: bar,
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

/// The bar of a form or of a page with its own [Scaffold], in place of an
/// [AppBar]: on phones just that, next to the sidebar the same [PageHeader] as
/// on list pages (ADR-116).
class PageBar extends StatelessWidget implements PreferredSizeWidget {
  const PageBar({
    this.title,
    this.actions = const [],
    this.backTo,
    this.fullWidth = false,
    super.key,
  });

  final Widget? title;

  /// [SaveAction] last.
  final List<Widget> actions;

  /// As in [AppPage.backTo].
  final String? backTo;
  final bool fullWidth;

  /// The most it may take: two lines with large text. It is as high as needed.
  @override
  Size get preferredSize => const Size.fromHeight(200);

  @override
  Widget build(BuildContext context) {
    if (!Readable.isWide(context)) {
      // An AppBar takes all the height it may; keep it to its own.
      return SizedBox(
        height: kToolbarHeight + MediaQuery.paddingOf(context).top,
        child: AppBar(
          leading: _linkBack(context, backTo),
          title: title,
          actions: [...actions, const SizedBox(width: 4)],
        ),
      );
    }
    final header = SafeArea(
      bottom: false,
      child: PageHeader.custom(title: title, actions: actions, backTo: backTo, large: false),
    );
    return fullWidth ? Readable.fullWidth(child: header) : header;
  }
}

/// Title and actions in the content's column, used next to the sidebar.
class PageHeader extends StatelessWidget {
  PageHeader({
    required String title,
    this.actions = const [],
    this.backTo,
    this.large = true,
    super.key,
  }) : title = Text(title);

  const PageHeader.custom({
    required this.title,
    this.actions = const [],
    this.backTo,
    this.large = true,
    super.key,
  });

  final Widget? title;
  final List<Widget> actions;
  final String? backTo;
  final bool large;

  static const _backWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final back = _back(context, backTo);
    final edge = Readable.inset(context) + 16;
    // The arrow hangs left of the edge where there is room, so the title
    // stays in line with what is below it.
    final hang = back != null && edge >= _backWidth + 8 ? _backWidth : 0.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(edge - hang, 16, edge, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          spacing: 16,
          overflowSpacing: 8,
          overflowAlignment: OverflowBarAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (back != null) SizedBox(width: _backWidth, child: back),
                if (title != null)
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: DefaultTextStyle.merge(
                        style: theme.textTheme.headlineMedium?.copyWith(fontSize: large ? 28 : 22),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        child: title!,
                      ),
                    ),
                  ),
              ],
            ),
            if (actions.isNotEmpty)
              IconButtonTheme(
                data: IconButtonThemeData(
                  style: IconButton.styleFrom(foregroundColor: theme.colorScheme.primary),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Back for a page opened by a link; null leaves it to the bar.
Widget? _linkBack(BuildContext context, String? backTo) {
  if (ModalRoute.of(context)?.impliesAppBarDismissal ?? false) return null;
  if (backTo == null || (backTo == '/more' && Readable.isWide(context))) return null;
  return BackButton(onPressed: () => context.go(backTo));
}

Widget? _back(BuildContext context, String? backTo) {
  final route = ModalRoute.of(context);
  if (!(route?.impliesAppBarDismissal ?? false)) return _linkBack(context, backTo);
  return route is PageRoute && route.fullscreenDialog ? const CloseButton() : const BackButton();
}

class _InColumn extends StatelessWidget {
  const _InColumn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: Readable.inset(context)),
    child: child,
  );
}

/// The main action of a page, such as "New": a plus top right on phones, a
/// button with text where there is room.
class AddAction extends StatelessWidget {
  const AddAction({required this.tooltip, required this.onPressed, super.key});

  /// What it does, e.g. "Add task"; the button's text next to the sidebar.
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Readable.isWide(context)
      ? FilledButton.icon(onPressed: onPressed, icon: const Icon(Icons.add), label: Text(tooltip))
      : IconButton(
          tooltip: tooltip,
          iconSize: 30,
          icon: const Icon(Icons.add),
          onPressed: onPressed,
        );
}

/// An [AddAction] with several ways to add something.
class AddMenuAction extends StatelessWidget {
  const AddMenuAction({required this.tooltip, required this.choices, super.key});

  final String tooltip;
  final List<({IconData icon, String label, VoidCallback onPressed})> choices;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final c in choices)
        MenuItemButton(leadingIcon: Icon(c.icon), onPressed: c.onPressed, child: Text(c.label)),
    ],
    builder: (context, controller, _) => AddAction(
      tooltip: tooltip,
      onPressed: () => controller.isOpen ? controller.close() : controller.open(),
    ),
  );
}

/// A further action of a page: an icon, with its text on a roomy desktop.
class PageAction extends StatelessWidget {
  const PageAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.shortLabel,
    super.key,
  });

  final String label;

  /// The visible text if [label] is long; the tooltip keeps the full one.
  final String? shortLabel;
  final IconData icon;
  final VoidCallback? onPressed;

  /// Below this width further actions stay icons, so the title keeps its line.
  static const textFrom = 1200.0;

  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width >= textFrom
      ? Tooltip(
          message: shortLabel == null ? '' : label,
          child: TextButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(shortLabel ?? label),
          ),
        )
      : IconButton(tooltip: label, icon: Icon(icon), onPressed: onPressed);
}

/// "Save" of a form: text in the phone's bar, a button next to the sidebar.
class SaveAction extends StatelessWidget {
  const SaveAction({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Readable.isWide(context)
      ? FilledButton(onPressed: onPressed, child: Text(label))
      : TextButton(onPressed: onPressed, child: Text(label));
}

/// The parts of a page as one control over its full width; for [AppPage.bottom].
/// Long labels get a little smaller instead of being cut off.
class PageTabs<T> extends StatelessWidget implements PreferredSizeWidget {
  const PageTabs({required this.tabs, required this.current, required this.onChanged, super.key});

  final Map<T, String> tabs;
  final T current;
  final ValueChanged<T> onChanged;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        // Little padding, so that four parts fit a phone in the same size.
        style: const ButtonStyle(
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 4)),
        ),
        segments: [
          for (final MapEntry(:key, :value) in tabs.entries)
            ButtonSegment(
              value: key,
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, maxLines: 1, softWrap: false),
              ),
            ),
        ],
        selected: {current},
        onSelectionChanged: (s) => onChanged(s.single),
      ),
    ),
  );
}

/// Filters and search above a list, in line with it.
class FilterBar extends StatelessWidget {
  const FilterBar({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: Readable.padding(context, const EdgeInsets.fromLTRB(16, 4, 16, 4)),
    child: SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    ),
  );
}

/// One choice among a few to narrow a list, as chips; tabs are [PageTabs].
class ChoiceFilter<T> extends StatelessWidget {
  const ChoiceFilter({
    required this.choices,
    required this.current,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> choices;
  final T current;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    // Without it the rows touch in the browser, where chips have no margin.
    runSpacing: 6,
    children: [
      for (final MapEntry(:key, :value) in choices.entries)
        ChoiceChip(
          label: Text(value),
          selected: key == current,
          showCheckmark: false,
          onSelected: (_) => onChanged(key),
        ),
    ],
  );
}

/// Search above a list; over the full width on phones.
class SearchField extends StatelessWidget {
  const SearchField({required this.hint, required this.onChanged, this.width = 260, super.key});

  final String hint;
  final ValueChanged<String> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: MediaQuery.sizeOf(context).width < 600 ? double.infinity : width,
    child: TextField(
      // Without a label the text sits in the middle, next to the icon.
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      onChanged: onChanged,
    ),
  );
}

/// An empty list: what belongs here, in a sentence, and the button for it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.text,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.otherLabel,
    this.onOther,
    super.key,
  });

  final String text;
  final IconData icon;

  /// Only for people who may do it.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// A second, less usual way.
  final String? otherLabel;
  final VoidCallback? onOther;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: theme.colorScheme.primary.withValues(alpha: 0.7)),
              const SizedBox(height: 16),
              Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add),
                  label: Text(actionLabel!),
                ),
              ],
              if (otherLabel != null && onOther != null) ...[
                const SizedBox(height: 8),
                TextButton(onPressed: onOther, child: Text(otherLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Puts the same room between the fields of a form.
List<Widget> spaced(List<Widget> children, {double gap = 14}) => [
  for (final (i, child) in children.indexed) ...[if (i > 0) SizedBox(height: gap), child],
];
