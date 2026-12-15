import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The look of the app, after Apple's Human Interface Guidelines (ADR-042):
/// system background, grouped blocks, the farm's vineyard green as tint, light
/// and dark following the device.
abstract final class AppTheme {
  static const tintLight = Color(0xFF4F7A22);
  static const tintDark = Color(0xFF8FC35A);

  // Apple's system colours (UIColor.systemBackground etc.).
  static const _backgroundLight = Color(0xFFFFFFFF);
  static const _groupedLight = Color(0xFFF2F2F7);
  static const _separatorLight = Color(0xFFD8D8DD);
  static const _backgroundDark = Color(0xFF000000);
  static const _groupedDark = Color(0xFF1C1C1E);
  static const _elevatedDark = Color(0xFF2C2C2E);
  static const _separatorDark = Color(0xFF38383A);

  /// Apple devices keep their system font (SF Pro), which may not be shipped
  /// elsewhere; Android and the web get Inter, which comes close.
  static String? get _fontFamily =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS)
      ? null
      : 'Inter';

  /// Grouped pages (like iOS settings): grey ground, white blocks; dark: black
  /// ground, dark grey blocks.
  static Color groupedBackground(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _backgroundDark : _groupedLight;

  static Color groupedCell(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _groupedDark : _backgroundLight;

  /// For [SliverAppBar.large]: the bar's title style would apply to the large
  /// and the shrunk title alike, so it moves to titleLarge (shrunk) and the
  /// large one takes headlineMedium.
  static ThemeData largeTitle(ThemeData theme) {
    final bar = theme.appBarTheme;
    return theme.copyWith(
      appBarTheme: AppBarThemeData(
        backgroundColor: bar.backgroundColor,
        foregroundColor: bar.foregroundColor,
        surfaceTintColor: bar.surfaceTintColor,
        elevation: bar.elevation,
        scrolledUnderElevation: bar.scrolledUnderElevation,
        shadowColor: bar.shadowColor,
        centerTitle: bar.centerTitle,
        actionsIconTheme: bar.actionsIconTheme,
        iconTheme: bar.iconTheme,
      ),
      textTheme: theme.textTheme.copyWith(titleLarge: bar.titleTextStyle),
    );
  }

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final tint = dark ? tintDark : tintLight;
    final background = dark ? _backgroundDark : _backgroundLight;
    final grouped = dark ? _groupedDark : _groupedLight;
    final elevated = dark ? _elevatedDark : _backgroundLight;
    final separator = dark ? _separatorDark : _separatorLight;
    final scheme = ColorScheme.fromSeed(seedColor: tint, brightness: brightness).copyWith(
      primary: tint,
      onPrimary: dark ? Colors.black : Colors.white,
      surface: background,
      surfaceContainerLowest: background,
      surfaceContainerLow: grouped,
      surfaceContainer: grouped,
      surfaceContainerHigh: elevated,
      surfaceContainerHighest: dark ? _elevatedDark : _groupedLight,
      outlineVariant: separator,
      surfaceTint: Colors.transparent,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: _fontFamily,
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
    );
    final text = base.textTheme;
    const pill = StadiumBorder();
    const buttonSize = Size(64, 48);
    // From the text theme, so buttons keep the app's font (Inter off Apple).
    final buttonText = text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
    return base.copyWith(
      // Large page titles (SliverAppBar.large) as Apple's 34 pt bold.
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontSize: 32, fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: separator,
        centerTitle: true,
        titleTextStyle: text.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        actionsIconTheme: IconThemeData(color: tint),
        iconTheme: IconThemeData(color: tint),
      ),
      // Cards are the white blocks on grey grouped pages.
      cardTheme: CardThemeData(
        color: dark ? _groupedDark : _backgroundLight,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
      ),
      dividerTheme: DividerThemeData(color: separator, thickness: 0.5, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: tint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize, shape: pill, textStyle: buttonText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: pill,
          side: BorderSide(color: separator),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: tint, textStyle: buttonText),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tint,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        // Hints and errors wrap instead of ending in "…" in narrow fields.
        errorMaxLines: 4,
        helperMaxLines: 4,
        filled: true,
        fillColor: grouped,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: tint, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: scheme.error),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: separator),
        backgroundColor: background,
        selectedColor: tint.withValues(alpha: dark ? 0.30 : 0.16),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        // Like Apple's segmented control: grey track, the chosen part a white pill,
        // all labels in the text colour (green unselected labels read as "chosen").
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? (dark ? const Color(0xFF5A5A5E) : elevated)
                : (dark ? _elevatedDark : _separatorLight.withValues(alpha: .55)),
          ),
          foregroundColor: WidgetStatePropertyAll(scheme.onSurface),
          iconColor: WidgetStatePropertyAll(scheme.onSurface),
          textStyle: WidgetStateProperty.resolveWith(
            (s) => text.labelLarge?.copyWith(
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          side: const WidgetStatePropertyAll(BorderSide.none),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: elevated,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? tint : null,
        ),
      ),
    );
  }
}
