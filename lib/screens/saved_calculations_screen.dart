import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/saved_calculations_provider.dart';
import '../utils/app_theme.dart';
import 'sip_calculator.dart';
import 'income_tax_calculator.dart';

class SavedCalculationsScreen extends StatelessWidget {
  const SavedCalculationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        backgroundColor: context.bg,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.maybePop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.text.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.arrow_back, color: context.text, size: 20),
          ),
        ),
        title: Text(
          'Saved Calculations',
          style: TextStyle(
              color: context.text, fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
      body: Consumer<SavedCalculationsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.calculations.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.save_outlined,
                      size: 80, color: context.textSub.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  Text(
                    'No saved calculations yet',
                    style: TextStyle(
                        fontSize: 16,
                        color: context.textSub,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: provider.calculations.length,
            itemBuilder: (context, index) {
              final calc = provider.calculations[index];
              return GestureDetector(
                onTap: () {
                  if (calc.type == 'SIP Calculator') {
                    final inputs = jsonDecode(calc.inputsJson) as Map<String, dynamic>;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SIPCalculatorScreen(initialData: inputs),
                      ),
                    );
                  } else if (calc.type == 'Income Tax Calculator') {
                    final inputs = jsonDecode(calc.inputsJson) as Map<String, dynamic>;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => IncomeTaxCalculatorScreen(initialData: inputs),
                      ),
                    );
                  }
                },
                child: Card(
                  color: context.card,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: context.border),
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              calc.title,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: context.text),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              calc.type,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF10B981)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        calc.resultSummary,
                        style: TextStyle(fontSize: 14, color: context.textSub),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${calc.date.day}/${calc.date.month}/${calc.date.year}',
                            style: TextStyle(
                                fontSize: 12,
                                color: context.textSub.withValues(alpha: 0.5)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.redAccent, size: 20),
                            onPressed: () {
                              _showDeleteConfirmation(context, calc.id!, provider);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showDeleteConfirmation(
      BuildContext context, int id, SavedCalculationsProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Calculation',
            style: TextStyle(color: context.text, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete this calculation?',
            style: TextStyle(color: context.textSub)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: context.textSub)),
          ),
          ElevatedButton(
            onPressed: () {
              provider.deleteCalculation(id);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
