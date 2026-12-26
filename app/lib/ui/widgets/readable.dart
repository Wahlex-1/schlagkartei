import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Keeps lines readable on wide screens (ADR-042): lists and forms take at
/// most [maxWidth] in the middle, like on the iPad, while they still scroll
/// over the whole width. Maps ignore it and fill the page.
class Readable extends StatelessWidget {
  const Readable({required this.child, super.key});

  static const maxWidth = 720.0;

  /// From this window width on the sidebar shows and pages have room for text
  /// on their buttons (ADR-042, ADR-116).
  static const wideFrom = 900.0;

  /// Whether the page stands next to the sidebar (tablet across, browser).
  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideFrom;

  /// Lets a page with a map or a wide table start at the edge of the window.
  static Widget fullWidth({required Widget child}) => _ReadableScope(inset: 0, child: child);

  final Widget child;

  /// Extra room left and right of the content here; 0 on phones.
  static double inset(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ReadableScope>()?.inset ?? 0;

  /// [base] widened by the room left and right, e.g. for a list's padding.
  static EdgeInsets padding(BuildContext context, EdgeInsets base) =>
      base + EdgeInsets.symmetric(horizontal: inset(context));

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _ReadableScope(
      inset: constraints.hasBoundedWidth ? math.max(0, (constraints.maxWidth - maxWidth) / 2) : 0,
      child: child,
    ),
  );
}

class _ReadableScope extends InheritedWidget {
  const _ReadableScope({required this.inset, required super.child});

  final double inset;

  @override
  bool updateShouldNotify(_ReadableScope old) => old.inset != inset;
}
