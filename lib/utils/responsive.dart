import 'package:flutter/material.dart';

/// App-wide responsive scaling utilities (width baseline: 390 logical px).
///
/// Use [Responsive.applyGlobal] inside [MaterialApp.builder] so every screen,
/// dialog, bottom sheet, and Text widget automatically scales with screen size
/// while honoring accessibility text scaling within safe bounds.
///
/// For widgets that declare explicit pixel sizes (icons, avatars, card widths,
/// padding), use the [ResponsiveContext] extensions (`context.rIcon(24)`,
/// `context.rSpace(16)`, `context.rFont(14)`).
class Responsive {
  Responsive._();

  /// Reference logical phone width used to design the app.
  static const double baseWidth = 390.0;

  /// Tablet breakpoint in logical pixels.
  static const double tabletBreakpoint = 600.0;

  /// Maximum readable content width on tablets / large landscape screens.
  static const double maxContentWidth = 780.0;

  /// Width-based scale factor clamped to avoid tiny text or oversized UI.
  static double scaleForWidth(double width) {
    if (width <= 0) return 1.0;
    return (width / baseWidth).clamp(0.85, 1.30);
  }

  /// Computes a gentle font scale factor combining screen width with the
  /// device accessibility text scale, clamped to prevent layout overflows.
  static double fontScaleFor(double width, double systemScale) {
    final widthScale = scaleForWidth(width);
    // Damped width scaling so large tablets stay refined and small phones stay crisp.
    final damped = (1.0 + (widthScale - 1.0) * 0.70).clamp(0.86, 1.22);
    return (damped * systemScale).clamp(0.82, 1.32);
  }

  /// Icon scale factor based on screen width.
  static double iconScaleFor(double width) {
    return scaleForWidth(width).clamp(0.85, 1.28);
  }

  /// Wraps the root app child inside [MaterialApp.builder] to provide:
  /// - Responsive `textScaler` across all 45+ screens, dialogs, and sheets
  /// - Responsive default `IconTheme` size
  /// - Centered max-width layout on tablets & wide landscape screens
  static Widget applyGlobal(BuildContext context, Widget child) {
    final mq = MediaQuery.of(context);
    final width = mq.size.width;
    final systemTextScale = mq.textScaler.scale(1.0);
    final targetFontScale = fontScaleFor(width, systemTextScale);
    final targetIconSize = 24.0 * iconScaleFor(width);

    final theme = Theme.of(context);
    final bgColor = theme.scaffoldBackgroundColor;

    final scaledChild = MediaQuery(
      data: mq.copyWith(
        textScaler: TextScaler.linear(targetFontScale),
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: targetIconSize),
        child: child,
      ),
    );

    if (width > maxContentWidth) {
      return ColoredBox(
        color: bgColor,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: scaledChild,
          ),
        ),
      );
    }

    return scaledChild;
  }
}

/// Convenient BuildContext extensions for responsive sizing.
extension ResponsiveContext on BuildContext {
  double get _screenWidth {
    final raw = MediaQuery.sizeOf(this).width;
    return raw > Responsive.maxContentWidth ? Responsive.maxContentWidth : raw;
  }

  bool get isCompact => MediaQuery.sizeOf(this).width < 360;
  bool get isTablet => MediaQuery.sizeOf(this).width >= Responsive.tabletBreakpoint;

  double get responsiveScale => Responsive.scaleForWidth(_screenWidth);

  /// Responsive dimension for padding, margins, card widths, and heights.
  double rSpace(double size) => size * responsiveScale;

  /// Responsive icon size for explicit `Icon(..., size: ...)` calls.
  double rIcon(double size) => size * Responsive.iconScaleFor(_screenWidth);

  /// Responsive font size (note: global `textScaler` already scales `Text`
  /// widgets, so use this sparingly only when a widget ignores `textScaler`).
  double rFont(double size) =>
      size * Responsive.scaleForWidth(_screenWidth).clamp(0.86, 1.22);
}
