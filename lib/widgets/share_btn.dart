import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../utils/app_theme.dart';
import '../utils/app_translations.dart';

/// Reusable AppBar share button component and plain-text share helper.
class ShareBtn extends StatelessWidget {
  final VoidCallback onPressed;
  final String? tooltip;
  final EdgeInsetsGeometry padding;

  const ShareBtn({
    super.key,
    required this.onPressed,
    this.tooltip,
    this.padding = const EdgeInsets.only(right: 8),
  });

  /// Google Play Store link appended to shared calculation results.
  static const String appLink =
      'https://play.google.com/store/apps/details?id=com.nexivo.financecalc';

  /// Shares a clean plain-text summary of the calculation via the OS share sheet.
  static void shareResult({
    required String type,
    required Map<String, dynamic> inputs,
    required String resultSummary,
  }) {
    final buffer = StringBuffer()
      ..writeln('$type — Finance Calculator')
      ..writeln('────────────────────────────')
      ..writeln(resultSummary);

    if (inputs.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Inputs:');
      inputs.forEach((key, value) {
        buffer.writeln('• ${_humanizeKey(key)}: $value');
      });
    }

    buffer
      ..writeln()
      ..writeln('Calculated using Finance Calculator:')
      ..writeln(appLink);

    Share.share(buffer.toString().trim(), subject: '$type Result');
  }

  static String _humanizeKey(String key) {
    final spaced = key.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (m) => '${m.group(1)} ${m.group(2)}',
    );
    if (spaced.isEmpty) return key;
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: IconButton(
        tooltip: (tooltip ?? 'Share').tr,
        icon: Icon(
          Icons.share_outlined,
          color: context.text,
        ),
        onPressed: onPressed,
      ),
    );
  }
}
