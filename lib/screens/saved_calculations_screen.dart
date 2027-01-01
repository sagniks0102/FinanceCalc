import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/saved_calculations_provider.dart';
import '../utils/app_theme.dart';
import 'aps_calculator.dart';
import 'b54ec_calculator.dart';
import 'cgt_calculator.dart';
import 'ci_calculator.dart';
import 'elss_calculator.dart';
import 'emi_calculator.dart';
import 'epf_calculator.dart';
import 'fd_calculator.dart';
import 'frsb_calculator.dart';
import 'gratuity_calculator.dart';
import 'gst_calculator.dart';
import 'income_tax_calculator.dart';
import 'inflation_calculator.dart';
import 'jjb_calculator.dart';
import 'kvp_calculator.dart';
import 'lumpsum_calculator.dart';
import 'mis_calculator.dart';
import 'nps_calculator.dart';
import 'nsc_calculator.dart';
import 'pli_calculator.dart';
import 'ppf_calculator.dart';
import 'rd_calculator.dart';
import 'rpli_calculator.dart';
import 'sb_calculator.dart';
import 'scss_calculator.dart';
import 'sgb_calculator.dart';
import 'si_calculator.dart';
import 'sip_calculator.dart';
import 'ssa_calculator.dart';
import 'swp_calculator.dart';
import 'sym_calculator.dart';
import 'td_calculator.dart';
import 'ups_calculator.dart';
import 'weight_price_calculator.dart';

class SavedCalculationsScreen extends StatefulWidget {
  const SavedCalculationsScreen({super.key});

  @override
  State<SavedCalculationsScreen> createState() =>
      _SavedCalculationsScreenState();
}

class _SavedCalculationsScreenState extends State<SavedCalculationsScreen> {
  String _selectedType = 'All';

  Widget? _buildScreenFor(String type, Map<String, dynamic> inputs) {
    switch (type) {
      case 'SIP Calculator':
        return SIPCalculatorScreen(initialData: inputs);
      case 'Income Tax Calculator':
        return IncomeTaxCalculatorScreen(initialData: inputs);
      case 'APS Calculator':
        return APSCalculatorScreen(initialData: inputs);
      case '54EC Bonds Calculator':
        return B54ECCalculatorScreen(initialData: inputs);
      case 'Capital Gains Tax Calculator':
        return CGTCalculatorScreen(initialData: inputs);
      case 'Compound Interest Calculator':
        return CompoundInterestScreen(initialData: inputs);
      case 'ELSS Calculator':
        return ELSSCalculatorScreen(initialData: inputs);
      case 'EMI Calculator':
        return EMICalculatorScreen(initialData: inputs);
      case 'EPF Calculator':
        return EPFCalculatorScreen(initialData: inputs);
      case 'FD Calculator':
        return FDCalculatorScreen(initialData: inputs);
      case 'FRSB Bonds Calculator':
        return FRSBCalculatorScreen(initialData: inputs);
      case 'Gratuity Calculator':
        return GratuityCalculatorScreen(initialData: inputs);
      case 'GST Calculator':
        return GSTCalculatorScreen(initialData: inputs);
      case 'Inflation Calculator':
        return InflationCalculatorScreen(initialData: inputs);
      case 'PMJJBY Calculator':
        return JJBCalculatorScreen(initialData: inputs);
      case 'KVP Calculator':
        return KVPCalculatorScreen(initialData: inputs);
      case 'Lumpsum Calculator':
        return LumpsumCalculatorScreen(initialData: inputs);
      case 'MIS Calculator':
        return MISCalculatorScreen(initialData: inputs);
      case 'NPS Calculator':
        return NPSCalculatorScreen(initialData: inputs);
      case 'NSC Calculator':
        return NSCCalculatorScreen(initialData: inputs);
      case 'PLI Calculator':
        return PLICalculatorScreen(initialData: inputs);
      case 'PPF Calculator':
        return PPFCalculatorScreen(initialData: inputs);
      case 'RD Calculator':
        return RDCalculatorScreen(initialData: inputs);
      case 'RPLI Calculator':
        return RPLICalculatorScreen(initialData: inputs);
      case 'PMSBY Calculator':
        return SBCalculatorScreen(initialData: inputs);
      case 'SCSS Calculator':
        return SCSSCalculatorScreen(initialData: inputs);
      case 'SGB Calculator':
        return SGBCalculatorScreen(initialData: inputs);
      case 'Simple Interest Calculator':
        return SimpleInterestScreen(initialData: inputs);
      case 'SSA Calculator':
        return SSACalculatorScreen(initialData: inputs);
      case 'SWP Calculator':
        return SWPCalculatorScreen(initialData: inputs);
      case 'PM-SYM Calculator':
        return SYMCalculatorScreen(initialData: inputs);
      case 'TD Calculator':
        return TDCalculatorScreen(initialData: inputs);
      case 'UPS Calculator':
        return UPSCalculatorScreen(initialData: inputs);
      case 'Weight & Price Calculator':
        return WeightPriceCalculatorScreen(initialData: inputs);
      default:
        return null;
    }
  }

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
            color: context.text,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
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
                  Icon(
                    Icons.save_outlined,
                    size: 80,
                    color: context.textSub.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No saved calculations yet',
                    style: TextStyle(
                      fontSize: 16,
                      color: context.textSub,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          final counts = <String, int>{};
          for (final calc in provider.calculations) {
            counts[calc.type] = (counts[calc.type] ?? 0) + 1;
          }
          final sortedTypes = counts.keys.toList()..sort();
          final availableTypes = ['All', ...sortedTypes];
          final activeFilter = availableTypes.contains(_selectedType)
              ? _selectedType
              : 'All';

          final filtered = activeFilter == 'All'
              ? provider.calculations
              : provider.calculations
                    .where((c) => c.type == activeFilter)
                    .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.filter_list_rounded,
                      size: 18,
                      color: context.textSub,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Filter',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.textSub,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 230),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF6366F1,
                            ).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(
                                0xFF6366F1,
                              ).withValues(alpha: 0.40),
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: activeFilter,
                              isDense: true,
                              isExpanded: true,
                              borderRadius: BorderRadius.circular(14),
                              dropdownColor: context.isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 20,
                                color: Color(0xFF10B981),
                              ),
                              style: TextStyle(
                                color: context.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                              items: availableTypes.map((type) {
                                final count = type == 'All'
                                    ? provider.calculations.length
                                    : (counts[type] ?? 0);
                                final isSelected = type == activeFilter;
                                return DropdownMenuItem<String>(
                                  value: type,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          type,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? const Color(0xFF10B981)
                                                : context.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFF6366F1,
                                          ).withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          '$count',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF10B981),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _selectedType = value);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final calc = filtered[index];
                    return GestureDetector(
                      onTap: () {
                        final inputs =
                            jsonDecode(calc.inputsJson) as Map<String, dynamic>;
                        final screen = _buildScreenFor(calc.type, inputs);
                        if (screen != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => screen),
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      calc.title,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: context.text,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF10B981,
                                      ).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      calc.type,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF10B981),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                calc.resultSummary,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.textSub,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${calc.date.day}/${calc.date.month}/${calc.date.year}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.textSub.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      _showDeleteConfirmation(
                                        context,
                                        calc.id!,
                                        provider,
                                      );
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
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeleteConfirmation(
    BuildContext context,
    int id,
    SavedCalculationsProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Calculation',
          style: TextStyle(color: context.text, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete this calculation?',
          style: TextStyle(color: context.textSub),
        ),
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
