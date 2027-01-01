import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/saved_calculation.dart';
import '../providers/saved_calculations_provider.dart';
import 'app_theme.dart';
import 'app_translations.dart';

/// Shared helper for saving calculator inputs & summaries to local SQLite
/// via [SavedCalculationsProvider] from a consistent top-AppBar button.
class SaveCalculationHelper {
  SaveCalculationHelper._();

  /// Renders the standard Save action button placed on the right side of the AppBar.
  static Widget appBarAction(
    BuildContext context, {
    required VoidCallback onPressed,
    bool isSaved = false,
  }) {
    return IconButton(
      tooltip: 'Save Calculation'.tr,
      icon: Icon(
        isSaved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
        color: context.text,
      ),
      onPressed: onPressed,
    );
  }

  /// Opens a consistent themed dialog asking the user for a title, then saves
  /// the calculation record via [SavedCalculationsProvider].
  static Future<void> showSaveDialog(
    BuildContext context, {
    required String type,
    required Map<String, dynamic> inputs,
    required String resultSummary,
    Color accentColor = const Color(0xFF6366F1),
    String? hintText,
    VoidCallback? onSaved,
  }) async {
    final titleController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Save Calculation'.tr,
          style: TextStyle(color: context.text, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: titleController,
          style: TextStyle(color: context.text),
          decoration: InputDecoration(
            hintText: (hintText ?? 'Enter title (e.g., My $type)').tr,
            hintStyle: TextStyle(color: context.textSub),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: context.border),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accentColor),
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'.tr, style: TextStyle(color: context.textSub)),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleController.text.trim();
              if (title.isEmpty) return;

              final calc = SavedCalculation(
                title: title,
                type: type,
                inputsJson: jsonEncode(inputs),
                resultSummary: resultSummary,
                date: DateTime.now(),
              );

              await Provider.of<SavedCalculationsProvider>(
                context,
                listen: false,
              ).addCalculation(calc);

              if (ctx.mounted) Navigator.pop(ctx);
              onSaved?.call();

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Calculation saved successfully!'.tr),
                    backgroundColor: const Color(0xFF10B981),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
            ),
            child: Text('Save'.tr),
          ),
        ],
      ),
    );

    titleController.dispose();
  }
}
