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
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: IconButton(
        tooltip: 'Save Calculation'.tr,
        icon: Icon(
          isSaved ? Icons.save_rounded : Icons.save_outlined,
          color: context.text,
        ),
        onPressed: onPressed,
      ),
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
    String? dialogTitle,
    String? hintText,
    String? initialTitle,
    VoidCallback? onSaved,
  }) {
    final provider =
        Provider.of<SavedCalculationsProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);

    return showDialog<void>(
      context: context,
      builder: (_) => _SaveCalculationDialog(
        type: type,
        inputs: inputs,
        resultSummary: resultSummary,
        accentColor: accentColor,
        dialogTitle: dialogTitle,
        hintText: hintText,
        initialTitle: initialTitle,
        onSaved: onSaved,
        provider: provider,
        messenger: messenger,
      ),
    );
  }
}

/// Stateful dialog widget so [TextEditingController] and [AnimationController]
/// are disposed only after the dialog's closing route animation completes
/// (avoiding "used after being disposed" exceptions).
class _SaveCalculationDialog extends StatefulWidget {
  final String type;
  final Map<String, dynamic> inputs;
  final String resultSummary;
  final Color accentColor;
  final String? dialogTitle;
  final String? hintText;
  final String? initialTitle;
  final VoidCallback? onSaved;
  final SavedCalculationsProvider provider;
  final ScaffoldMessengerState? messenger;

  const _SaveCalculationDialog({
    required this.type,
    required this.inputs,
    required this.resultSummary,
    required this.accentColor,
    required this.dialogTitle,
    required this.hintText,
    required this.initialTitle,
    required this.onSaved,
    required this.provider,
    required this.messenger,
  });

  @override
  State<_SaveCalculationDialog> createState() => _SaveCalculationDialogState();
}

class _SaveCalculationDialogState extends State<_SaveCalculationDialog>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _titleController;
  late final AnimationController _shakeController;
  late final Animation<double> _shakeOffset;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _shakeOffset = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 10.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: 0.0), weight: 1),
    ]).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'Please enter a title'.tr);
      _shakeController.forward(from: 0);
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    FocusScope.of(context).unfocus();

    final calc = SavedCalculation(
      title: title,
      type: widget.type,
      inputsJson: jsonEncode(widget.inputs),
      resultSummary: widget.resultSummary,
      date: DateTime.now(),
    );

    try {
      await widget.provider.addCalculation(calc);
      if (mounted) Navigator.pop(context);
      widget.onSaved?.call();
      widget.messenger?.showSnackBar(
        SnackBar(
          content: Text('Calculation saved successfully!'.tr),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      debugPrint('SaveCalculationHelper: Failed to save — $e');
      if (mounted) setState(() => _saving = false);
      widget.messenger?.showSnackBar(
        SnackBar(
          content: Text('Failed to save calculation. Please try again.'.tr),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        (widget.dialogTitle ?? 'Save Calculation').tr,
        style: TextStyle(color: context.text, fontWeight: FontWeight.bold),
      ),
      content: AnimatedBuilder(
        animation: _shakeOffset,
        builder: (context, child) => Transform.translate(
          offset: Offset(_shakeOffset.value, 0),
          child: child,
        ),
        child: TextField(
          controller: _titleController,
          style: TextStyle(color: context.text),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          onChanged: (value) {
            if (_errorText != null && value.trim().isNotEmpty) {
              setState(() => _errorText = null);
            }
          },
          decoration: InputDecoration(
            hintText:
                (widget.hintText ?? 'Enter title (e.g., My ${widget.type})').tr,
            hintStyle: TextStyle(color: context.textSub),
            errorText: _errorText,
            errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 12),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: context.border),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: widget.accentColor),
            ),
            errorBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.redAccent),
            ),
            focusedErrorBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.redAccent, width: 2),
            ),
          ),
          autofocus: true,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text('Cancel'.tr, style: TextStyle(color: context.textSub)),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.accentColor,
            foregroundColor: Colors.white,
          ),
          child: Text('Save'.tr),
        ),
      ],
    );
  }
}
