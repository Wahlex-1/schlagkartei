import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Apple's glass (ADR-042): a translucent, blurred pane floating over maps
/// and lists, e.g. the tab bar and the buttons on a map.
class Glass extends StatelessWidget {
  const Glass({required this.child, this.radius = 24, this.color, super.key});

  final Widget child;
  final double radius;

  /// A tinted pane, e.g. for the main action; null is plain glass.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color ?? scheme.surfaceContainerHigh.withValues(alpha: 0.78),
            borderRadius: shape,
            border: Border.all(color: scheme.onSurface.withValues(alpha: 0.08)),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

/// Text and icon colour on a tinted pane.
Color _onColor(Color color) =>
    ThemeData.estimateBrightnessForColor(color) == Brightness.dark ? Colors.white : Colors.black;

/// A round glass button with an icon, e.g. "centre on me" over the map.
class GlassButton extends StatelessWidget {
  const GlassButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    super.key,
  });

  static const size = 48.0;

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Switched on, e.g. a layer that is shown; the button is then tinted.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        toggled: selected ? true : null,
        child: Glass(
          radius: size / 2,
          color: selected ? scheme.primary : null,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: size,
              child: Icon(icon, size: 24, color: selected ? scheme.onPrimary : scheme.primary),
            ),
          ),
        ),
      ),
    );
  }
}

/// A large glass button with icon and label, easy to hit with gloves, e.g.
/// "Pause" and "Finish" in running work. [compact] puts both in one line.
class GlassAction extends StatelessWidget {
  const GlassAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.compact = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// Fills the button, e.g. red for "Finish"; null is plain glass.
  final Color? color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = color == null ? scheme.primary : _onColor(color!);
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: compact ? 15 : 16, fontWeight: FontWeight.w600, color: foreground),
    );
    return Glass(
      radius: compact ? 24 : 22,
      color: color,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: compact ? 48 : 76,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: compact
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 22, color: foreground),
                      const SizedBox(width: 8),
                      Flexible(child: text),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 30, color: foreground),
                      const SizedBox(height: 4),
                      text,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
