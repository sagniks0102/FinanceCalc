import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/saved_calculation.dart';
import '../providers/saved_calculations_provider.dart';
import '../utils/app_settings.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../utils/income_tax_2026.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/slider_input_card.dart';

class IncomeTaxCalculatorScreen extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const IncomeTaxCalculatorScreen({super.key, this.initialData});

  @override
  State<IncomeTaxCalculatorScreen> createState() =>
      _IncomeTaxCalculatorScreenState();
}

class _IncomeTaxCalculatorScreenState extends State<IncomeTaxCalculatorScreen> {
  static const Color _accent = Color(0xFF059669);
  static const Color _oldColor = Color(0xFFD97706);
  static const Color _newColor = Color(0xFF2563EB);

  late IncomeTax2026Input _input;
  int _selectedTab = 0; // 0: Inputs, 1: Comparison, 2: Tools, 3: Guide
  bool _detailedMode = true;
  bool _slabInspectNew = true;

  // Accordion state for Excel blocks 1-7
  final Set<int> _expandedBlocks = {1, 2, 4, 6, 7};

  // Interactive HRA tool state
  double _hraBasicDa = 750000;
  double _hraReceived = 300000;
  double _hraRentPaid = 360000;

  // Interactive Sec 134 (80GG) tool state
  double _s134RentPaid = 180000;

  // What-if simulator toggles
  bool _whatIfMaxEmployerNps = false;
  bool _whatIfExtraOwnNps50k = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _input = IncomeTax2026Input.fromJson(widget.initialData!);
    } else {
      _input = IncomeTax2026Input.excelDefaults();
    }
    if (_input.basicPlusDaForNps > 0) {
      _hraBasicDa = _input.basicPlusDaForNps;
    } else if (_input.grossSalary > 0) {
      _hraBasicDa = (_input.grossSalary * 0.5).roundToDouble();
    }
  }

  IncomeTax2026Comparison get _comp => IncomeTax2026Engine.calculate(_input);

  String _fmtRs(double value) =>
      AppSettings.instance.formatRupee(value, noDecimals: true);

  void _resetToDefaults() {
    setState(() {
      _input = IncomeTax2026Input.excelDefaults();
      _whatIfMaxEmployerNps = false;
      _whatIfExtraOwnNps50k = false;
    });
    _showSnack('Reset to Excel workbook defaults (₹15,00,000 salary)');
  }

  void _clearAll() {
    setState(() {
      _input = IncomeTax2026Input.zero();
      _whatIfMaxEmployerNps = false;
      _whatIfExtraOwnNps50k = false;
    });
    _showSnack('All income and deduction fields cleared');
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveCalculation() async {
    final comp = _comp;
    final betterStr = switch (comp.betterRegime) {
      BetterRegime.newRegime => 'New Regime saves ${_fmtRs(comp.savings)}',
      BetterRegime.oldRegime => 'Old Regime saves ${_fmtRs(comp.savings)}',
      BetterRegime.equal => 'Both regimes equal',
    };

    final titleCtrl = TextEditingController(
      text: 'FY 26-27 (${AppSettings.instance.formatShort(_input.grossSalary)})',
    );
    final savedTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Tax Computation'),
        content: TextField(
          controller: titleCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Profile Name',
            hintText: 'e.g. FY 2026-27 Salary Plan',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, titleCtrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (savedTitle == null || savedTitle.isEmpty || !mounted) return;

    final summary =
        'New: ${_fmtRs(comp.newRegime.totalTax)} | Old: ${_fmtRs(comp.oldRegime.totalTax)} ($betterStr)';
    try {
      final provider =
          Provider.of<SavedCalculationsProvider>(context, listen: false);
      await provider.addCalculation(
        SavedCalculation(
          title: savedTitle,
          type: 'Income Tax Calculator',
          inputsJson: jsonEncode(_input.toJson()),
          resultSummary: summary,
          date: DateTime.now(),
        ),
      );
      _showSnack('Saved "$savedTitle" to Saved Calculations');
    } catch (_) {
      _showSnack('Unable to save calculation right now');
    }
  }

  void _shareReport() {
    final c = _comp;
    final rec = switch (c.betterRegime) {
      BetterRegime.newRegime =>
        'NEW REGIME saves ${_fmtRs(c.savings)} (stay in default regime u/s 202(1))',
      BetterRegime.oldRegime =>
        'OLD REGIME saves ${_fmtRs(c.savings)} (opt out u/s 202(4)(b))',
      BetterRegime.equal => 'Both regimes equal — New Regime (default) is simpler.',
    };

    final report = StringBuffer()
      ..writeln('Income Tax Computation — FY 2026-27 (Tax Year 2026-27)')
      ..writeln('Income-tax Act, 2025 & Rules, 2026')
      ..writeln('Age Category: ${_input.ageCategory.label} | 8-Metro City: ${_input.isMetro8Cities ? "Yes" : "No"}')
      ..writeln('--------------------------------------------------')
      ..writeln('Recommendation: $rec')
      ..writeln('')
      ..writeln('OLD REGIME:')
      ..writeln('  Gross Total Income : ${_fmtRs(c.oldRegime.grossTotalIncome)}')
      ..writeln('  Chapter VIII Ded.  : ${_fmtRs(c.oldRegime.totalChapterVIIIDeductions)}')
      ..writeln('  Taxable Income     : ${_fmtRs(c.oldRegime.taxableIncome)}')
      ..writeln('  Slab Tax           : ${_fmtRs(c.oldRegime.slabTax)}')
      ..writeln('  Rebate u/s 156     : ${_fmtRs(c.oldRegime.rebate)}')
      ..writeln('  Surcharge          : ${_fmtRs(c.oldRegime.surcharge)}')
      ..writeln('  Health & Ed Cess 4%: ${_fmtRs(c.oldRegime.cess)}')
      ..writeln('  TOTAL TAX PAYABLE  : ${_fmtRs(c.oldRegime.totalTax)} (${c.oldRegime.effectiveRateOnGtiPercent.toStringAsFixed(1)}%)')
      ..writeln('  Suggested Mo. TDS  : ${_fmtRs(c.oldRegime.monthlyTds)}')
      ..writeln('')
      ..writeln('NEW REGIME (Default s.202(1)):')
      ..writeln('  Gross Total Income : ${_fmtRs(c.newRegime.grossTotalIncome)}')
      ..writeln('  Employer NPS s.124 : ${_fmtRs(c.newRegime.sec124EmployerNps)}')
      ..writeln('  Taxable Income     : ${_fmtRs(c.newRegime.taxableIncome)}')
      ..writeln('  Slab Tax           : ${_fmtRs(c.newRegime.slabTax)}')
      ..writeln('  Rebate / Relief    : ${_fmtRs(c.newRegime.rebate + c.newRegime.marginalReliefRebateSaved)}')
      ..writeln('  Surcharge          : ${_fmtRs(c.newRegime.surcharge)}')
      ..writeln('  Health & Ed Cess 4%: ${_fmtRs(c.newRegime.cess)}')
      ..writeln('  TOTAL TAX PAYABLE  : ${_fmtRs(c.newRegime.totalTax)} (${c.newRegime.effectiveRateOnGtiPercent.toStringAsFixed(1)}%)')
      ..writeln('  Suggested Mo. TDS  : ${_fmtRs(c.newRegime.monthlyTds)}');

    Share.share(report.toString(), subject: 'FY 2026-27 Income Tax Report');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettings.instance.updateListener,
      builder: (_, __) {
        final comp = _comp;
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
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Income Tax Calculator',
                  style: TextStyle(
                    color: context.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'FY 2026-27 • Income-tax Act, 2025',
                  style: TextStyle(
                    color: context.textSub,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Save profile',
                icon: Icon(Icons.bookmark_add_outlined, color: context.text),
                onPressed: _saveCalculation,
              ),
              IconButton(
                tooltip: 'Share report',
                icon: Icon(Icons.share_outlined, color: context.text),
                onPressed: _shareReport,
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: context.text),
                onSelected: (v) {
                  if (v == 'defaults') _resetToDefaults();
                  if (v == 'clear') _clearAll();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'defaults',
                    child: Text('Reset to Excel Defaults'),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Text('Clear All Fields to ₹0'),
                  ),
                ],
              ),
            ],
          ),
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _heroSummaryCard(comp),
                  _tabSelector(),
                  if (_selectedTab == 0) _buildInputsTab(comp),
                  if (_selectedTab == 1) _buildComparisonTab(comp),
                  if (_selectedTab == 2) _buildToolsTab(comp),
                  if (_selectedTab == 3) _buildGuideTab(),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
          bottomNavigationBar: const BannerAdWidget(),
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Hero Summary Card
  // ──────────────────────────────────────────────────────────────────────────
  Widget _heroSummaryCard(IncomeTax2026Comparison comp) {
    final newBetter = comp.betterRegime == BetterRegime.newRegime;
    final oldBetter = comp.betterRegime == BetterRegime.oldRegime;

    final recHeadline = switch (comp.betterRegime) {
      BetterRegime.newRegime =>
        'NEW REGIME saves ${_fmtRs(comp.savings)}',
      BetterRegime.oldRegime =>
        'OLD REGIME saves ${_fmtRs(comp.savings)}',
      BetterRegime.equal => 'Both regimes have equal tax',
    };
    final recSub = switch (comp.betterRegime) {
      BetterRegime.newRegime =>
        'Stay in the default regime under section 202(1).',
      BetterRegime.oldRegime =>
        'Opt out of section 202(1) in your return u/s 202(4)(b) & inform employer for TDS.',
      BetterRegime.equal =>
        'The New Regime (default) requires fewer proofs and is simpler.',
    };

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF065F46), Color(0xFF059669), Color(0xFF10B981)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Side-by-side regime boxes
          Row(
            children: [
              Expanded(
                child: _regimeHeroTile(
                  title: 'NEW REGIME',
                  subtitle: 'Default s.202(1)',
                  tax: comp.newRegime.totalTax,
                  monthlyTds: comp.newRegime.monthlyTds,
                  effRate: comp.newRegime.effectiveRateOnGtiPercent,
                  isWinner: newBetter,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _regimeHeroTile(
                  title: 'OLD REGIME',
                  subtitle: 'Opt-out s.202(4)',
                  tax: comp.oldRegime.totalTax,
                  monthlyTds: comp.oldRegime.monthlyTds,
                  effRate: comp.oldRegime.effectiveRateOnGtiPercent,
                  isWinner: oldBetter,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Recommendation pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFFFDE68A),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recHeadline,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        recSub,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _regimeHeroTile({
    required String title,
    required String subtitle,
    required double tax,
    required double monthlyTds,
    required double effRate,
    required bool isWinner,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWinner
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isWinner
              ? const Color(0xFFFDE68A)
              : Colors.white.withValues(alpha: 0.18),
          width: isWinner ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              if (isWinner)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'BETTER',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _fmtRs(tax),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'TDS: ${_fmtRs(monthlyTds)}/mo • ${effRate.toStringAsFixed(1)}%',
            style: const TextStyle(color: Colors.white70, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Navigation Tabs
  // ──────────────────────────────────────────────────────────────────────────
  Widget _tabSelector() {
    const tabs = [
      (0, 'Inputs', Icons.tune_rounded),
      (1, 'Compare', Icons.compare_arrows_rounded),
      (2, 'Tools', Icons.auto_awesome_rounded),
      (3, 'Guide', Icons.menu_book_rounded),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: context.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.border),
        ),
        child: Row(
          children: tabs.map((t) {
            final selected = _selectedTab == t.$1;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTab = t.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: selected ? _accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        t.$3,
                        size: 14,
                        color: selected ? Colors.white : context.textSub,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          t.$2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : context.textSub,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // TAB 0: Inputs (Quick Mode + Full 7-Block Excel Detailed Mode)
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildInputsTab(IncomeTax2026Comparison comp) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quick vs Detailed mode bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.border),
            ),
            child: Row(
              children: [
                Icon(
                  _detailedMode
                      ? Icons.table_rows_rounded
                      : Icons.flash_on_rounded,
                  size: 18,
                  color: _accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _detailedMode
                            ? 'Detailed Workbook Mode (All 7 Blocks)'
                            : 'Quick Salaried Mode',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: context.text,
                        ),
                      ),
                      Text(
                        _detailedMode
                            ? 'Matches every yellow input cell from the Excel sheet'
                            : 'Essential fields only — switch to Detailed for full Act 2025 inputs',
                        style: TextStyle(fontSize: 10.5, color: context.textSub),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _detailedMode,
                  activeTrackColor: _accent.withValues(alpha: 0.4),
                  activeThumbColor: _accent,
                  onChanged: (v) => setState(() => _detailedMode = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (!_detailedMode) ...[
            _quickModeInputs(),
          ] else ...[
            _block1FilingDetails(),
            const SizedBox(height: 10),
            _block2Income(),
            const SizedBox(height: 10),
            _block3BothRegimes(comp),
            const SizedBox(height: 10),
            _block4OldOnly(comp),
            const SizedBox(height: 10),
            _block5SalaryDeductions(comp),
            const SizedBox(height: 10),
            _block6HouseProperty(comp),
            const SizedBox(height: 10),
            _block7ChapterVIII(comp),
          ],
        ],
      ),
    );
  }

  Widget _quickModeInputs() {
    return Column(
      children: [
        _ageAndMetroCard(),
        const SizedBox(height: 12),
        SliderInputCard(
          label: 'Gross Annual Salary / Pension',
          value: _input.grossSalary.clamp(0, 10000000),
          min: 0,
          max: 10000000,
          divisions: 200,
          color: _accent,
          minLabel: '₹0',
          maxLabel: '₹1Cr',
          isRupee: true,
          onChanged: (v) => setState(() => _input = _input.copyWith(grossSalary: v)),
        ),
        const SizedBox(height: 10),
        _cardWrap(
          child: Column(
            children: [
              _RupeeFieldRow(
                label: 'HRA Exemption (Rule 279)',
                hint: 'Old regime only • 50% in 8 metro cities',
                badge: 'OLD',
                badgeColor: _oldColor,
                value: _input.hraExemption,
                helperActionLabel: 'Calculate HRA',
                onHelperTap: () => setState(() => _selectedTab = 2),
                onChanged: (v) =>
                    setState(() => _input = _input.copyWith(hraExemption: v)),
              ),
              _divider(),
              _RupeeFieldRow(
                label: 'Section 123 (was 80C) — EPF, PPF, ELSS, LIC',
                hint: 'Cap ₹1,50,000',
                badge: 'OLD',
                badgeColor: _oldColor,
                value: _input.sec123,
                capWarningLimit: 150000,
                onChanged: (v) =>
                    setState(() => _input = _input.copyWith(sec123: v)),
              ),
              _divider(),
              _RupeeFieldRow(
                label: 'Section 126 (was 80D) — Self & Family Health',
                hint: _input.ageCategory == AgeCategory.below60
                    ? 'Cap ₹25,000'
                    : 'Cap ₹50,000 (Senior)',
                badge: 'OLD',
                badgeColor: _oldColor,
                value: _input.sec126Self,
                capWarningLimit:
                    _input.ageCategory == AgeCategory.below60 ? 25000 : 50000,
                onChanged: (v) =>
                    setState(() => _input = _input.copyWith(sec126Self: v)),
              ),
              _divider(),
              _RupeeFieldRow(
                label: 'Self-Occupied Home Loan Interest',
                hint: 'Old cap ₹2,00,000 • ₹0 in New regime',
                badge: 'OLD',
                badgeColor: _oldColor,
                value: _input.selfOccupiedLoanInterest,
                capWarningLimit: 200000,
                onChanged: (v) => setState(
                    () => _input = _input.copyWith(selfOccupiedLoanInterest: v)),
              ),
              _divider(),
              _RupeeFieldRow(
                label: 'Employer NPS u/s 124(1)/(2) (was 80CCD(2))',
                hint: 'Up to 14% Basic+DA (New) / 10% Pvt Old',
                badge: 'BOTH',
                badgeColor: _accent,
                value: _input.sec124EmployerNps,
                onChanged: (v) => setState(
                    () => _input = _input.copyWith(sec124EmployerNps: v)),
              ),
              _divider(),
              _RupeeFieldRow(
                label: 'Basic + DA (for Employer NPS cap)',
                hint: 'Required to apply 14% / 10% NPS cap',
                value: _input.basicPlusDaForNps,
                onChanged: (v) => setState(
                    () => _input = _input.copyWith(basicPlusDaForNps: v)),
              ),
              _divider(),
              _RupeeFieldRow(
                label: 'Professional Tax u/s 19(1) Sl.1',
                hint: 'Old regime only',
                badge: 'OLD',
                badgeColor: _oldColor,
                value: _input.professionalTax,
                onChanged: (v) => setState(
                    () => _input = _input.copyWith(professionalTax: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ageAndMetroCard() {
    return _cardWrap(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Age Category (Resident Individual)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.text,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: AgeCategory.values.map((age) {
              final selected = _input.ageCategory == age;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: age != AgeCategory.superSenior ? 6 : 0,
                  ),
                  child: GestureDetector(
                    onTap: () => setState(
                        () => _input = _input.copyWith(ageCategory: age)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 6),
                      decoration: BoxDecoration(
                        color: selected
                            ? _accent.withValues(alpha: 0.14)
                            : context.bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? _accent : context.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            age == AgeCategory.below60
                                ? '< 60 yrs'
                                : age == AgeCategory.senior
                                    ? '60–79 yrs'
                                    : '80+ yrs',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selected ? _accent : context.text,
                            ),
                          ),
                          Text(
                            'Old Ex: ${AppSettings.instance.formatShort(age.oldBasicExemption)}',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: context.textSub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Work in 8 Metro Cities? (Rule 279/280)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Mumbai, Kolkata, Delhi, Chennai, Hyderabad, Pune, Ahmedabad, Bengaluru',
                      style: TextStyle(fontSize: 10.5, color: context.textSub),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _input.isMetro8Cities,
                activeTrackColor: _accent.withValues(alpha: 0.4),
                activeThumbColor: _accent,
                onChanged: (v) =>
                    setState(() => _input = _input.copyWith(isMetro8Cities: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _block1FilingDetails() {
    return _blockCard(
      blockNumber: 1,
      title: '1. Filing Details (Resident Individual)',
      subtitle:
          '${_input.ageCategory.label} • Metro: ${_input.isMetro8Cities ? "Yes" : "No"}',
      child: _ageAndMetroCardContent(),
    );
  }

  Widget _ageAndMetroCardContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Tax Year',
                style: TextStyle(fontSize: 12, color: context.textSub)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _newColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'TY 2026-27 (1 Apr 2026 – 31 Mar 2027)',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: _newColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Age Category (at any time during TY 2026-27)',
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, color: context.text),
        ),
        const SizedBox(height: 8),
        Row(
          children: AgeCategory.values.map((age) {
            final selected = _input.ageCategory == age;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: age != AgeCategory.superSenior ? 6 : 0,
                ),
                child: GestureDetector(
                  onTap: () =>
                      setState(() => _input = _input.copyWith(ageCategory: age)),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? _accent.withValues(alpha: 0.14)
                          : context.bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? _accent : context.border,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          age == AgeCategory.below60
                              ? 'Below 60'
                              : age == AgeCategory.senior
                                  ? 'Senior 60–79'
                                  : 'Super 80+',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: selected ? _accent : context.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Old: ${_fmtRs(age.oldBasicExemption)}',
                          style:
                              TextStyle(fontSize: 9.5, color: context.textSub),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Work in 8 Metro Cities?',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.text,
                    ),
                  ),
                  Text(
                    'Mumbai, Kolkata, Delhi, Chennai, Hyderabad, Pune, Ahmedabad, Bengaluru (Rule 279/280)',
                    style: TextStyle(fontSize: 10.5, color: context.textSub),
                  ),
                ],
              ),
            ),
            Switch(
              value: _input.isMetro8Cities,
              activeTrackColor: _accent.withValues(alpha: 0.4),
              activeThumbColor: _accent,
              onChanged: (v) =>
                  setState(() => _input = _input.copyWith(isMetro8Cities: v)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _block2Income() {
    final totalIncomeEntered = _input.grossSalary +
        _input.familyPension +
        _input.savingsInterest +
        _input.depositInterest +
        _input.dividendIncome +
        _input.otherSlabIncome;
    return _blockCard(
      blockNumber: 2,
      title: '2. Income Sources',
      subtitle: 'Total entered: ${_fmtRs(totalIncomeEntered)}',
      child: Column(
        children: [
          SliderInputCard(
            label: 'Gross salary / pension from employer',
            value: _input.grossSalary.clamp(0, 10000000),
            min: 0,
            max: 10000000,
            divisions: 200,
            color: _accent,
            minLabel: '₹0',
            maxLabel: '₹1Cr',
            isRupee: true,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(grossSalary: v)),
          ),
          const SizedBox(height: 6),
          _RupeeFieldRow(
            label: 'Exact Gross Salary / Pension (incl. > ₹1Cr)',
            hint: 'Includes allowances, perquisites, meal vouchers, gifts',
            value: _input.grossSalary,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(grossSalary: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Family pension received (if any)',
            hint: 's.93(1)(d) auto deduction: lower of 1/3 or ₹25K New / ₹15K Old',
            value: _input.familyPension,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(familyPension: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Savings account interest',
            hint: 'Auto-drives s.153 (was 80TTA/80TTB) in Old regime',
            value: _input.savingsInterest,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(savingsInterest: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'FD / RD / other deposit interest',
            hint: 'Bank, co-op bank & post office deposits qualify for Seniors u/s 153',
            value: _input.depositInterest,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(depositInterest: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Dividend income',
            hint: 'Taxed at slab rates',
            value: _input.dividendIncome,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(dividendIncome: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Any other income (taxable at slab)',
            hint: 'Exclude lottery/winnings & capital gains',
            value: _input.otherSlabIncome,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(otherSlabIncome: v)),
          ),
        ],
      ),
    );
  }

  Widget _block3BothRegimes(IncomeTax2026Comparison comp) {
    final total = comp.newRegime.bothRegimeExemptions;
    return _blockCard(
      blockNumber: 3,
      title: '3. Salary Exemptions — BOTH Regimes',
      subtitle: 'Auto-capped total: ${_fmtRs(total)}',
      badge: 'BOTH',
      badgeColor: _accent,
      child: Column(
        children: [
          _RupeeFieldRow(
            label: 'Gratuity — s.19(1) Table Sl.3–6',
            hint: 'Non-govt cap ₹20,00,000',
            value: _input.gratuity,
            capWarningLimit: 2000000,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(gratuity: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Leave encashment on retirement — s.19(1) Sl.13/14',
            hint: 'Non-govt cap ₹25,00,000',
            value: _input.leaveEncashment,
            capWarningLimit: 2500000,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(leaveEncashment: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Commuted pension — s.19(1) Sl.7–9',
            hint: 'Govt full; others 1/3 (with gratuity) or 1/2',
            value: _input.commutedPension,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(commutedPension: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'VRS compensation — s.19(1) Sl.12',
            hint: 'Cap ₹5,00,000; once in a lifetime',
            value: _input.vrsCompensation,
            capWarningLimit: 500000,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(vrsCompensation: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Retrenchment compensation — s.19(1) Sl.10/11',
            hint: 'Cap ₹5,00,000 (notified limit)',
            value: _input.retrenchmentCompensation,
            capWarningLimit: 500000,
            onChanged: (v) => setState(
                () => _input = _input.copyWith(retrenchmentCompensation: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Official-duty allowances — Sch III Sl.12, Rule 280(1)',
            hint: 'Tour/transfer travel, daily allowance on tour, duty conveyance',
            value: _input.officialDutyAllowances,
            onChanged: (v) => setState(
                () => _input = _input.copyWith(officialDutyAllowances: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Specially-abled transport allowance — Rule 280(2) Sl.10',
            hint: _input.isMetro8Cities
                ? 'Metro cap ₹1,80,000/yr (₹15,000/mo)'
                : 'Non-metro cap ₹96,000/yr (₹8,000/mo)',
            value: _input.transportAllowanceSpeciallyAbled,
            capWarningLimit: _input.isMetro8Cities ? 180000 : 96000,
            onChanged: (v) => setState(() => _input =
                _input.copyWith(transportAllowanceSpeciallyAbled: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Free meals / meal vouchers — Rule 15 Table IV Sl.3',
            hint: 'Nil value up to ₹200 per meal (enter exempt total)',
            value: _input.freeMealsVouchers,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(freeMealsVouchers: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Employer gifts / vouchers in the year — Rule 15 Sl.4',
            hint: _input.giftsAndVouchers >= 15000
                ? '⚠ ≥ ₹15,000: ENTIRE gift amount is taxable (₹0 exempt)'
                : 'Nil if strictly BELOW ₹15,000; at/above ₹15K fully taxable',
            isWarningState: _input.giftsAndVouchers >= 15000,
            value: _input.giftsAndVouchers,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(giftsAndVouchers: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Any other item allowed in BOTH regimes',
            hint: 'e.g. DA on specially-abled transport allowance, exempt PF',
            value: _input.otherBothRegimeExempt,
            onChanged: (v) => setState(
                () => _input = _input.copyWith(otherBothRegimeExempt: v)),
          ),
          const SizedBox(height: 8),
          _autoSubtotalRow(
            'Total Block 3 (Both Regimes, capped)',
            _fmtRs(total),
          ),
        ],
      ),
    );
  }

  Widget _block4OldOnly(IncomeTax2026Comparison comp) {
    final total = comp.oldRegime.oldOnlyExemptions;
    return _blockCard(
      blockNumber: 4,
      title: '4. Allowance Exemptions — OLD Regime Only',
      subtitle: 'Auto-capped total: ${_fmtRs(total)}',
      badge: 'OLD ONLY',
      badgeColor: _oldColor,
      child: Column(
        children: [
          _RupeeFieldRow(
            label: 'HRA — Schedule III Sl.11, Rule 279',
            hint: '50% in 8 metro cities / 40% elsewhere',
            value: _input.hraExemption,
            helperActionLabel: 'HRA Calculator',
            onHelperTap: () => setState(() => _selectedTab = 2),
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(hraExemption: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Leave Travel Concession (LTA) — Sch III Sl.8',
            hint: '2 journeys in a block of 4 years',
            value: _input.ltaExemption,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(ltaExemption: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Children education allowance — Rule 280(2) Sl.7',
            hint: '₹3,000/mo/child, max 2 children = cap ₹72,000',
            value: _input.childrenEducationAllowance,
            capWarningLimit: 72000,
            onChanged: (v) => setState(
                () => _input = _input.copyWith(childrenEducationAllowance: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Hostel allowance — Rule 280(2) Sl.8',
            hint: '₹9,000/mo/child, max 2 children = cap ₹2,16,000',
            value: _input.hostelAllowance,
            capWarningLimit: 216000,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(hostelAllowance: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Other OLD-only allowances',
            hint: 'Helper, uniform, academic/research, area allowances',
            value: _input.otherOldOnlyAllowances,
            onChanged: (v) => setState(
                () => _input = _input.copyWith(otherOldOnlyAllowances: v)),
          ),
          const SizedBox(height: 8),
          _autoSubtotalRow('Total Old-Only Exemptions', _fmtRs(total)),
        ],
      ),
    );
  }

  Widget _block5SalaryDeductions(IncomeTax2026Comparison comp) {
    return _blockCard(
      blockNumber: 5,
      title: '5. Deductions from Salary — Section 19',
      subtitle:
          'Std Ded: ${_fmtRs(comp.newRegime.standardDeduction)} New / ${_fmtRs(comp.oldRegime.standardDeduction)} Old',
      child: Column(
        children: [
          _autoSubtotalRow(
            'Standard Deduction — s.19(1) Sl.2 (Auto)',
            'Old ${_fmtRs(comp.oldRegime.standardDeduction)} | New ${_fmtRs(comp.newRegime.standardDeduction)}',
          ),
          const SizedBox(height: 8),
          _RupeeFieldRow(
            label: 'Professional Tax — s.19(1) Sl.1',
            hint: 'Allowed in OLD regime only',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.professionalTax,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(professionalTax: v)),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Note: Entertainment allowance deduction does not exist in the Income-tax Act, 2025.',
              style: TextStyle(fontSize: 10.5, color: context.textSub),
            ),
          ),
        ],
      ),
    );
  }

  Widget _block6HouseProperty(IncomeTax2026Comparison comp) {
    return _blockCard(
      blockNumber: 6,
      title: '6. House Property (Self-Occupied & Let-Out)',
      subtitle:
          'Old: ${_fmtRs(comp.oldRegime.housePropertyNet)} | New: ${_fmtRs(comp.newRegime.housePropertyNet)}',
      child: Column(
        children: [
          _RupeeFieldRow(
            label: 'Self-occupied: home loan interest',
            hint: 'Old cap ₹2,00,000 • NIL in New regime u/s 202(2)(a)(v)',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.selfOccupiedLoanInterest,
            capWarningLimit: 200000,
            onChanged: (v) => setState(
                () => _input = _input.copyWith(selfOccupiedLoanInterest: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Let-out: annual rent received',
            hint: '30% standard deduction applied on (Rent − Municipal Tax)',
            value: _input.letOutAnnualRent,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(letOutAnnualRent: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Let-out: municipal taxes paid',
            value: _input.letOutMunicipalTax,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(letOutMunicipalTax: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Let-out: home loan interest',
            value: _input.letOutLoanInterest,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(letOutLoanInterest: v)),
          ),
          const SizedBox(height: 8),
          _autoSubtotalRow(
            'Let-out income / (loss) after 30% std ded',
            _fmtRs(comp.letOutIncomeOrLoss),
          ),
          if (comp.oldRegime.housePropertyLossCarryForward > 0 ||
              comp.newRegime.housePropertyLossCarryForward > 0) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _oldColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Set-off cap: Old regime caps HP loss set-off at ₹2,00,000 (carry forward 8 yrs: ${_fmtRs(comp.oldRegime.housePropertyLossCarryForward)}). New regime disallows HP loss set-off against salary (unabsorbed: ${_fmtRs(comp.newRegime.housePropertyLossCarryForward)}).',
                style: TextStyle(fontSize: 10.5, color: context.text),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _block7ChapterVIII(IncomeTax2026Comparison comp) {
    final self80dCap =
        _input.ageCategory == AgeCategory.below60 ? 25000.0 : 50000.0;
    final parent80dCap = _input.parentsSenior ? 50000.0 : 25000.0;
    return _blockCard(
      blockNumber: 7,
      title: '7. Chapter VIII Deductions (s.123 to s.154)',
      subtitle:
          'Old: ${_fmtRs(comp.oldRegime.totalChapterVIIIDeductions)} | New (Emp NPS): ${_fmtRs(comp.newRegime.sec124EmployerNps)}',
      child: Column(
        children: [
          _RupeeFieldRow(
            label: 'Section 123 (was 80C) — PF, PPF, ELSS, LIC, Tuition',
            hint: 'Cap ₹1,50,000 (Schedule XV)',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec123,
            capWarningLimit: 150000,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec123: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Section 124(3) (was 80CCD(1B)) — Additional Own NPS',
            hint: 'Cap ₹50,000',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec124_3,
            capWarningLimit: 50000,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec124_3: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Section 126 (was 80D) — Health Insurance: Self/Family',
            hint: 'Auto cap ${_fmtRs(self80dCap)} by your age',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec126Self,
            capWarningLimit: self80dCap,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec126Self: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Section 126 — Health Insurance: Parents',
            hint: 'Cap ${_fmtRs(parent80dCap)}',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec126Parents,
            capWarningLimit: parent80dCap,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec126Parents: v)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Parents are senior citizens (60+)?',
                  style: TextStyle(fontSize: 12, color: context.textSub)),
              Switch(
                value: _input.parentsSenior,
                activeTrackColor: _accent.withValues(alpha: 0.4),
                activeThumbColor: _accent,
                onChanged: (v) =>
                    setState(() => _input = _input.copyWith(parentsSenior: v)),
              ),
            ],
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Section 124(1)/(2) (was 80CCD(2)) — Employer NPS',
            hint: 'New: 14% Basic+DA (all) | Old: 14% Govt / 10% Private',
            badge: 'BOTH',
            badgeColor: _accent,
            value: _input.sec124EmployerNps,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec124EmployerNps: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Your Basic Salary + DA (for Employer NPS cap)',
            hint: 'Needed to compute 14% / 10% ceiling',
            value: _input.basicPlusDaForNps,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(basicPlusDaForNps: v)),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text('Employer Type:',
                    style: TextStyle(fontSize: 12, color: context.textSub)),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Private (10% Old)',
                          style: TextStyle(fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                      selected: _input.employerType == EmployerType.private,
                      onSelected: (_) => setState(() => _input =
                          _input.copyWith(employerType: EmployerType.private)),
                    ),
                    ChoiceChip(
                      label: const Text('Govt (14%)',
                          style: TextStyle(fontSize: 11.5)),
                      visualDensity: VisualDensity.compact,
                      selected: _input.employerType == EmployerType.government,
                      onSelected: (_) => setState(() => _input =
                          _input.copyWith(employerType: EmployerType.government)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Section 129 (was 80E) — Education Loan Interest',
            hint: 'No cap; initial year + 7 years',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec129EduLoan,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec129EduLoan: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Section 133 (was 80G) — Donations (eligible amount)',
            hint: 'No cash above ₹2,000; 50%/100% rules apply',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec133Donations,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec133Donations: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Section 134 (was 80GG) — Rent Paid (no HRA received)',
            hint: 'Cap: least of ₹60K / 25% income / rent − 10%',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec134RentPaid,
            helperActionLabel: 's.134 Helper',
            onHelperTap: () => setState(() => _selectedTab = 2),
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(sec134RentPaid: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Sections 154 / 127 / 128 (was 80U / 80DD / 80DDB)',
            hint: 'Disability / dependant / specified disease',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.sec154DisabilityMedical,
            onChanged: (v) => setState(
                () => _input = _input.copyWith(sec154DisabilityMedical: v)),
          ),
          _divider(),
          _RupeeFieldRow(
            label: 'Other Chapter VIII deductions',
            hint: 'e.g. political party donation',
            badge: 'OLD',
            badgeColor: _oldColor,
            value: _input.otherChapterVIII,
            onChanged: (v) =>
                setState(() => _input = _input.copyWith(otherChapterVIII: v)),
          ),
          const SizedBox(height: 8),
          _autoSubtotalRow(
            'Section 153 (was 80TTA/80TTB) Interest Deduction (Auto, Old)',
            _fmtRs(comp.oldRegime.sec153Interest),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // TAB 1: Side-by-Side Comparison, Slab Breakdown & Take-Home Pay
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildComparisonTab(IncomeTax2026Comparison comp) {
    final oldR = comp.oldRegime;
    final newR = comp.newRegime;

    final rows = <(String, String, String, bool)>[
      ('Gross salary / pension', _fmtRs(oldR.grossSalary), _fmtRs(newR.grossSalary), false),
      ('Less: s.19 exemptions (Block 3)', _fmtRs(oldR.bothRegimeExemptions), _fmtRs(newR.bothRegimeExemptions), false),
      ('Less: Old-only allowances (Block 4)', _fmtRs(oldR.oldOnlyExemptions), _fmtRs(0), false),
      ('Less: Standard deduction s.19(1)', _fmtRs(oldR.standardDeduction), _fmtRs(newR.standardDeduction), false),
      ('Less: Professional tax', _fmtRs(oldR.professionalTax), _fmtRs(0), false),
      ('Net Salary Income', _fmtRs(oldR.netSalary), _fmtRs(newR.netSalary), true),
      ('Family pension (less s.93(1)(d))', _fmtRs(oldR.netFamilyPension), _fmtRs(newR.netFamilyPension), false),
      ('Interest + dividend + other', _fmtRs(oldR.interestDividendOtherIncome), _fmtRs(newR.interestDividendOtherIncome), false),
      ('House property income / (loss)', _fmtRs(oldR.housePropertyNet), _fmtRs(newR.housePropertyNet), false),
      ('GROSS TOTAL INCOME', _fmtRs(oldR.grossTotalIncome), _fmtRs(newR.grossTotalIncome), true),
      ('Less: s.123 (cap ₹1.5L)', _fmtRs(oldR.sec123), _fmtRs(0), false),
      ('Less: s.124(3) (cap ₹50K)', _fmtRs(oldR.sec124_3), _fmtRs(0), false),
      ('Less: s.126 health insurance', _fmtRs(oldR.sec126), _fmtRs(0), false),
      ('Less: s.124(1)/(2) employer NPS', _fmtRs(oldR.sec124EmployerNps), _fmtRs(newR.sec124EmployerNps), false),
      ('Less: s.153 interest (auto)', _fmtRs(oldR.sec153Interest), _fmtRs(0), false),
      ('Less: s.129+133+134+154+other', _fmtRs(oldR.otherChapterVIII), _fmtRs(0), false),
      ('TOTAL TAXABLE INCOME', _fmtRs(oldR.taxableIncome), _fmtRs(newR.taxableIncome), true),
      ('Tax at slab rates', _fmtRs(oldR.slabTax), _fmtRs(newR.slabTax), false),
      ('Less: Rebate u/s 156', _fmtRs(oldR.rebate), _fmtRs(newR.rebate), false),
      if (newR.marginalReliefRebateSaved > 0)
        ('Marginal relief u/s 156(2)(b)', _fmtRs(0), '- ${_fmtRs(newR.marginalReliefRebateSaved)}', false),
      ('Tax after rebate & relief', _fmtRs(oldR.taxAfterRebate), _fmtRs(newR.taxAfterRebate), false),
      ('Surcharge rate', '${(oldR.surchargeRate * 100).toStringAsFixed(0)}%', '${(newR.surchargeRate * 100).toStringAsFixed(0)}%', false),
      ('Surcharge (with marginal relief)', _fmtRs(oldR.surcharge), _fmtRs(newR.surcharge), false),
      ('Health & Education Cess @ 4%', _fmtRs(oldR.cess), _fmtRs(newR.cess), false),
      ('TOTAL TAX PAYABLE', _fmtRs(oldR.totalTax), _fmtRs(newR.totalTax), true),
      ('Effective rate on GTI', '${oldR.effectiveRateOnGtiPercent.toStringAsFixed(1)}%', '${newR.effectiveRateOnGtiPercent.toStringAsFixed(1)}%', false),
      ('Suggested monthly TDS', _fmtRs(oldR.monthlyTds), _fmtRs(newR.monthlyTds), true),
    ];

    final inspected = _slabInspectNew ? newR : oldR;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Take-Home Paycheck Card
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Net Take-Home Paycheck (Estimated)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.text,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _takeHomeBox(
                        'New Regime In-Hand',
                        comp.netTakeHomeNewAnnual,
                        _newColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _takeHomeBox(
                        'Old Regime In-Hand',
                        comp.netTakeHomeOldAnnual,
                        _oldColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Slab-by-slab breakdown card
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Slab-by-Slab Tax Breakdown',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.text,
                        ),
                      ),
                    ),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('New')),
                        ButtonSegment(value: false, label: Text('Old')),
                      ],
                      selected: {_slabInspectNew},
                      onSelectionChanged: (s) =>
                          setState(() => _slabInspectNew = s.first),
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        textStyle: WidgetStateProperty.all(
                          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Taxable Income: ${_fmtRs(inspected.taxableIncome)} → Slab Tax: ${_fmtRs(inspected.slabTax)}',
                  style: TextStyle(fontSize: 11.5, color: context.textSub),
                ),
                const SizedBox(height: 10),
                ...inspected.slabBreakdown.map((slice) {
                  final frac = inspected.slabTax > 0
                      ? (slice.taxAmount / inspected.slabTax).clamp(0.0, 1.0)
                      : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: context.rSpace(88).clamp(74.0, 114.0),
                              child: Text(
                                slice.rangeLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.text,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '${slice.ratePercent.toInt()}%',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'on ${_fmtRs(slice.taxableInSlab)}',
                                style: TextStyle(
                                    fontSize: 11, color: context.textSub),
                              ),
                            ),
                            Text(
                              _fmtRs(slice.taxAmount),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: context.text,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 4,
                            backgroundColor: context.border,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _slabInspectNew ? _newColor : _oldColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Full Excel Block 8 Table
          _cardWrap(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '8. Full Computation — Old vs New Regime',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.text,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text('Particulars',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: context.text)),
                      ),
                      const Expanded(
                        flex: 3,
                        child: Text('OLD',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _oldColor)),
                      ),
                      const Expanded(
                        flex: 3,
                        child: Text('NEW',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _newColor)),
                      ),
                    ],
                  ),
                ),
                ...rows.map((r) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 9),
                      decoration: BoxDecoration(
                        color: r.$4
                            ? context.border.withValues(alpha: 0.28)
                            : Colors.transparent,
                        border: Border(
                          bottom: BorderSide(color: context.border, width: 0.6),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Text(
                              r.$1,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight:
                                    r.$4 ? FontWeight.w700 : FontWeight.w400,
                                color: r.$4 ? context.text : context.textSub,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              r.$2,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight:
                                    r.$4 ? FontWeight.w700 : FontWeight.w500,
                                color: context.text,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              r.$3,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight:
                                    r.$4 ? FontWeight.w700 : FontWeight.w500,
                                color: context.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _takeHomeBox(String label, double annual, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${_fmtRs(annual / 12)} /mo',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.text,
              ),
            ),
          ),
          Text(
            '${_fmtRs(annual)} /yr',
            style: TextStyle(fontSize: 10.5, color: context.textSub),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // TAB 2: Extra Features — Break-Even, What-If, Headroom, HRA & s.134 Tools
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildToolsTab(IncomeTax2026Comparison comp) {
    final breakEvenExtra =
        IncomeTax2026Engine.calculateExtraOldDeductionsToBreakEven(_input);
    final tips = IncomeTax2026Engine.generateTips(_input, comp);

    final hraRes = IncomeTax2026Engine.calculateHraExemption(
      basicPlusDaAnnual: _hraBasicDa,
      hraReceivedAnnual: _hraReceived,
      rentPaidAnnual: _hraRentPaid,
      isMetro8Cities: _input.isMetro8Cities,
    );

    final s134Res = IncomeTax2026Engine.calculateSec134RentDeduction(
      rentPaidAnnual: _s134RentPaid,
      adjustedTotalIncome: comp.oldRegime.grossTotalIncome,
    );

    // What-If calculation
    final effectiveBasic = _input.basicPlusDaForNps > 0
        ? _input.basicPlusDaForNps
        : _input.grossSalary * 0.5;
    final simInput = _input.copyWith(
      basicPlusDaForNps: _whatIfMaxEmployerNps ? effectiveBasic : null,
      sec124EmployerNps:
          _whatIfMaxEmployerNps ? effectiveBasic * 0.14 : _input.sec124EmployerNps,
      sec124_3: _whatIfExtraOwnNps50k ? 50000 : _input.sec124_3,
    );
    final simComp = IncomeTax2026Engine.calculate(simInput);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Break-even & What-If Simulator
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.balance_rounded, color: _accent, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Regime Break-Even & What-If Simulator',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: context.text,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    comp.betterRegime == BetterRegime.oldRegime
                        ? 'Old Regime already beats New Regime by ${_fmtRs(comp.savings)}.'
                        : breakEvenExtra == null || breakEvenExtra <= 0
                            ? 'Break-even not applicable at current income.'
                            : 'You would need ${_fmtRs(breakEvenExtra)} of additional Old-Regime deductions/exemptions (HRA, 80D, Home Loan, NPS) for Old Regime to match New Regime.',
                    style: TextStyle(fontSize: 12, color: context.text),
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text(
                    'What if Employer invests 14% Basic+DA in NPS (s.124)?',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Works in BOTH New & Old regimes (assumes Basic+DA = ${_fmtRs(effectiveBasic)})',
                    style: TextStyle(fontSize: 10.5, color: context.textSub),
                  ),
                  value: _whatIfMaxEmployerNps,
                  activeTrackColor: _accent.withValues(alpha: 0.4),
                  activeThumbColor: _accent,
                  onChanged: (v) => setState(() => _whatIfMaxEmployerNps = v),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text(
                    'What if I invest ₹50,000 extra in Own NPS (s.124(3))?',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Old regime exclusive deduction (was 80CCD(1B))',
                    style: TextStyle(fontSize: 10.5, color: context.textSub),
                  ),
                  value: _whatIfExtraOwnNps50k,
                  activeTrackColor: _oldColor.withValues(alpha: 0.4),
                  activeThumbColor: _oldColor,
                  onChanged: (v) => setState(() => _whatIfExtraOwnNps50k = v),
                ),
                if (_whatIfMaxEmployerNps || _whatIfExtraOwnNps50k) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _newColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _newColor.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Simulated Tax Outcome:',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: context.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'New Regime: ${_fmtRs(simComp.newRegime.totalTax)} (saves ${_fmtRs(math.max(0, comp.newRegime.totalTax - simComp.newRegime.totalTax))})',
                          style: TextStyle(fontSize: 11.5, color: context.text),
                        ),
                        Text(
                          'Old Regime: ${_fmtRs(simComp.oldRegime.totalTax)} (saves ${_fmtRs(math.max(0, comp.oldRegime.totalTax - simComp.oldRegime.totalTax))})',
                          style: TextStyle(fontSize: 11.5, color: context.text),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Deduction Utilization Headroom
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deduction Limit Utilization',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.text,
                  ),
                ),
                const SizedBox(height: 10),
                _headroomBar('s.123 (was 80C)', comp.oldRegime.sec123, 150000),
                _headroomBar('s.124(3) Own NPS', comp.oldRegime.sec124_3, 50000),
                _headroomBar(
                  's.126 Self Health',
                  math.min(
                    _input.sec126Self,
                    _input.ageCategory == AgeCategory.below60 ? 25000 : 50000,
                  ),
                  _input.ageCategory == AgeCategory.below60 ? 25000 : 50000,
                ),
                _headroomBar(
                  's.124(1)/(2) Employer NPS (New 14%)',
                  comp.newRegime.sec124EmployerNps,
                  math.max(1, _input.basicPlusDaForNps * 0.14),
                  zeroIfNoBase: _input.basicPlusDaForNps <= 0,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Personalized Tips & Statutory Alerts
          if (tips.isNotEmpty) ...[
            _cardWrap(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Smart Insights & Alerts',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.text,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...tips.map((t) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (t.isWarning ? Colors.red : _accent)
                              .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: (t.isWarning ? Colors.red : _accent)
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              t.isWarning
                                  ? Icons.warning_amber_rounded
                                  : Icons.tips_and_updates_rounded,
                              size: 18,
                              color: t.isWarning ? Colors.red : _accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: context.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t.description,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: context.textSub,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 4. Interactive HRA Calculator (Rule 279)
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.home_work_rounded,
                        color: _oldColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'HRA Exemption Calculator (Rule 279)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '50% applies to all 8 metro cities (incl. Hyderabad, Pune, Ahmedabad, Bengaluru for FY 2026-27).',
                  style: TextStyle(fontSize: 11, color: context.textSub),
                ),
                const SizedBox(height: 8),
                _RupeeFieldRow(
                  label: 'Annual Basic + DA',
                  value: _hraBasicDa,
                  onChanged: (v) => setState(() => _hraBasicDa = v),
                ),
                _divider(),
                _RupeeFieldRow(
                  label: 'Annual HRA Received',
                  value: _hraReceived,
                  onChanged: (v) => setState(() => _hraReceived = v),
                ),
                _divider(),
                _RupeeFieldRow(
                  label: 'Annual Rent Paid',
                  value: _hraRentPaid,
                  onChanged: (v) => setState(() => _hraRentPaid = v),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('8-Metro City (50% vs 40%)',
                        style: TextStyle(fontSize: 12, color: context.textSub)),
                    Switch(
                      value: _input.isMetro8Cities,
                      activeTrackColor: _accent.withValues(alpha: 0.4),
                      activeThumbColor: _accent,
                      onChanged: (v) => setState(
                          () => _input = _input.copyWith(isMetro8Cities: v)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _autoSubtotalRow(
                    '1. Actual HRA received', _fmtRs(hraRes.actualHra)),
                const SizedBox(height: 4),
                _autoSubtotalRow(
                  '2. Rent paid − 10% Basic+DA',
                  _fmtRs(hraRes.rentMinusTenPercentSalary),
                ),
                const SizedBox(height: 4),
                _autoSubtotalRow(
                  '3. ${hraRes.metroPercentRate.toInt()}% of Basic+DA',
                  _fmtRs(hraRes.metroPercentOfSalary),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _input = _input.copyWith(hraExemption: hraRes.exemptHra);
                    });
                    _showSnack(
                        'Applied ${_fmtRs(hraRes.exemptHra)} to Block 4 HRA Exemption');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _oldColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                      'Apply Exempt HRA (${_fmtRs(hraRes.exemptHra)}) to Calculator'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 5. Interactive Section 134 (was 80GG) Helper
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Section 134 (was 80GG) Rent Deduction Helper',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'For salaried individuals NOT receiving HRA (Old regime only).',
                  style: TextStyle(fontSize: 11, color: context.textSub),
                ),
                const SizedBox(height: 8),
                _RupeeFieldRow(
                  label: 'Annual Rent Paid',
                  value: _s134RentPaid,
                  onChanged: (v) => setState(() => _s134RentPaid = v),
                ),
                const SizedBox(height: 6),
                _autoSubtotalRow(
                    '1. Statutory Max', _fmtRs(s134Res.statutoryMax60k)),
                const SizedBox(height: 4),
                _autoSubtotalRow('2. 25% of Gross Total Income',
                    _fmtRs(s134Res.twentyFivePercentIncome)),
                const SizedBox(height: 4),
                _autoSubtotalRow('3. Rent − 10% of GTI',
                    _fmtRs(s134Res.rentMinusTenPercentIncome)),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _input = _input.copyWith(
                          sec134RentPaid: s134Res.eligibleDeduction);
                    });
                    _showSnack(
                        'Applied ${_fmtRs(s134Res.eligibleDeduction)} to Section 134');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                      'Apply ${_fmtRs(s134Res.eligibleDeduction)} to Section 134'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headroomBar(
    String label,
    double used,
    double cap, {
    bool zeroIfNoBase = false,
  }) {
    final pct = zeroIfNoBase ? 0.0 : (used / cap).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(label,
                    style: TextStyle(fontSize: 11.5, color: context.text)),
              ),
              Text(
                zeroIfNoBase
                    ? 'Enter Basic+DA'
                    : '${_fmtRs(used)} / ${_fmtRs(cap)}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.textSub,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6,
              backgroundColor: context.border,
              valueColor: const AlwaysStoppedAnimation<Color>(_accent),
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // TAB 3: FY 2026-27 Statutory Reference Guide (from Reference & Cover tabs)
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildGuideTab() {
    const newSlabs = [
      ('₹0 – ₹4,00,000', 'Nil', 'Rebate s.156(2) up to ₹60K if ≤ ₹12L'),
      ('₹4,00,001 – ₹8,00,000', '5%', 'Max slab tax ₹20,000'),
      ('₹8,00,001 – ₹12,00,000', '10%', 'Marginal relief just above ₹12L'),
      ('₹12,00,001 – ₹16,00,000', '15%', 'Standard deduction ₹75,000'),
      ('₹16,00,001 – ₹20,00,000', '20%', 'Surcharge capped at 25%'),
      ('₹20,00,001 – ₹24,00,000', '25%', ''),
      ('Above ₹24,00,000', '30%', ''),
    ];

    const changes2026 = [
      ('HRA 50% Cities', '4 metros', '8 cities (+HYD, PUNE, AMD, BLR)', 'Rule 279'),
      ('Children Education', '₹100/mo/child', '₹3,000/mo/child (max 2)', 'Rule 280(2) Sl.7'),
      ('Hostel Allowance', '₹300/mo/child', '₹9,000/mo/child (max 2)', 'Rule 280(2) Sl.8'),
      ('Transport (Specially-abled)', '₹3,200/mo', '₹15K metro / ₹8K other + DA', 'Rule 280(2) Sl.10'),
      ('Free Meals / Vouchers', '₹50/meal (Old)', '₹200/meal (Both regimes)', 'Rule 15 Table IV'),
      ('Employer Gifts', 'Nil < ₹5,000', 'Nil < ₹15,000 (Both regimes)', 'Rule 15 Table IV'),
      ('Entertainment Allowance', 'Up to ₹5K (Govt)', 'Removed in 2025 Act', 's.19 Table'),
    ];

    const renumberedForms = [
      ('Form 16 (Salary TDS)', 'Form No. 130'),
      ('Form 12BA (Perquisites)', 'Form No. 123'),
      ('Form 12BB (Employee Claims)', 'Form No. 124'),
      ('Form 15G / 15H (No-TDS)', 'Form No. 121'),
      ('Form 10E (Arrears Relief s.157)', 'Form No. 39'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New Regime Slabs — Section 202(1) (All Ages)',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.text),
                ),
                const SizedBox(height: 8),
                ...newSlabs.map((s) => Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: context.border, width: 0.6))),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Text(s.$1,
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: context.text)),
                          ),
                          SizedBox(
                            width: 42,
                            child: Text(s.$2,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _accent)),
                          ),
                          Expanded(
                            flex: 4,
                            child: Text(s.$3,
                                style: TextStyle(
                                    fontSize: 10.5, color: context.textSub)),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 8),
                Text(
                  'Old Regime (FA 2026 Part I-B): Exemption ₹2.5L (<60) / ₹3L (60–79) / ₹5L (80+); 5% to ₹5L; 20% to ₹10L; 30% above. Rebate ₹12,500 up to ₹5L (s.156(1)). Std Ded ₹50,000.',
                  style: TextStyle(fontSize: 11, color: context.textSub),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What Changed from FY 2025-26 (Rules 2026)',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.text),
                ),
                const SizedBox(height: 8),
                ...changes2026.map((c) => Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(
                                  color: context.border, width: 0.6))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(c.$1,
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: context.text)),
                              Text(c.$4,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: _newColor)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Old: ${c.$2}  →  FY 2026-27: ${c.$3}',
                            style:
                                TextStyle(fontSize: 11, color: context.textSub),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _cardWrap(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Renumbered Forms & Filing Deadlines (Rules 2026)',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.text),
                ),
                const SizedBox(height: 8),
                ...renumberedForms.map((f) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(f.$1,
                              style: TextStyle(
                                  fontSize: 11.5, color: context.textSub)),
                          Text(f.$2,
                              style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.text)),
                        ],
                      ),
                    )),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'ITR Due Date (Salaried, non-business): 31 July 2027 under section 263(1). Does not cover capital gains, business income, or lottery/special-rate income.',
                    style: TextStyle(fontSize: 11, color: context.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Shared UI helpers
  // ──────────────────────────────────────────────────────────────────────────
  Widget _blockCard({
    required int blockNumber,
    required String title,
    required String subtitle,
    required Widget child,
    String? badge,
    Color? badgeColor,
  }) {
    final isExpanded = _expandedBlocks.contains(blockNumber);
    return Container(
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.border),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedBlocks.remove(blockNumber);
                } else {
                  _expandedBlocks.add(blockNumber);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: context.text,
                                ),
                              ),
                            ),
                            if (badge != null) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (badgeColor ?? _accent)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badge,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: badgeColor ?? _accent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style:
                              TextStyle(fontSize: 11, color: context.textSub),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: context.textSub,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                children: [
                  Divider(height: 1, color: context.border),
                  const SizedBox(height: 10),
                  child,
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardWrap({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(14),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.border),
      ),
      child: child,
    );
  }

  Widget _autoSubtotalRow(String label, String valueText) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _newColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: context.text,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            valueText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _newColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Divider(height: 14, thickness: 0.6, color: context.border);
}

// ─────────────────────────────────────────────────────────────────────────────
// Clean Rupee Input Row with cap badge & focus-safe controller synchronization
// ─────────────────────────────────────────────────────────────────────────────
class _RupeeFieldRow extends StatefulWidget {
  final String label;
  final String? hint;
  final String? badge;
  final Color? badgeColor;
  final double value;
  final double? capWarningLimit;
  final bool isWarningState;
  final String? helperActionLabel;
  final VoidCallback? onHelperTap;
  final ValueChanged<double> onChanged;

  const _RupeeFieldRow({
    required this.label,
    this.hint,
    this.badge,
    this.badgeColor,
    required this.value,
    this.capWarningLimit,
    this.isWarningState = false,
    this.helperActionLabel,
    this.onHelperTap,
    required this.onChanged,
  });

  @override
  State<_RupeeFieldRow> createState() => _RupeeFieldRowState();
}

class _RupeeFieldRowState extends State<_RupeeFieldRow> {
  late TextEditingController _ctrl;
  late FocusNode _focus;
  late double _lastVal;

  @override
  void initState() {
    super.initState();
    _lastVal = widget.value;
    _ctrl = TextEditingController(text: _format(_lastVal));
    _focus = FocusNode()
      ..addListener(() {
        if (_focus.hasFocus) {
          _ctrl.selection =
              TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
        } else {
          _ctrl.text = _format(_lastVal);
        }
      });
  }

  @override
  void didUpdateWidget(covariant _RupeeFieldRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _lastVal && !_focus.hasFocus) {
      _lastVal = widget.value;
      _ctrl.text = _format(_lastVal);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _format(double v) =>
      AppSettings.instance.formatNumber(v, noDecimals: true);

  void _onTextChanged(String text) {
    final clean = text.replaceAll(',', '').trim();
    if (clean.isEmpty) {
      _lastVal = 0;
      widget.onChanged(0);
      return;
    }
    final parsed = double.tryParse(clean);
    if (parsed == null) return;
    final nonNeg = parsed < 0 ? 0.0 : parsed;
    _lastVal = nonNeg;
    widget.onChanged(nonNeg);
  }

  @override
  Widget build(BuildContext context) {
    final isCapped = widget.capWarningLimit != null &&
        widget.value > widget.capWarningLimit!;
    final showWarn = widget.isWarningState || isCapped;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.text,
                      ),
                    ),
                  ),
                  if (widget.badge != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: (widget.badgeColor ?? const Color(0xFF059669))
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        widget.badge!,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: widget.badgeColor ?? const Color(0xFF059669),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (widget.hint != null) ...[
                const SizedBox(height: 2),
                Text(
                  isCapped
                      ? '${widget.hint} (capped at ₹${AppSettings.instance.formatNumber(widget.capWarningLimit!, noDecimals: true)})'
                      : widget.hint!,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: showWarn ? Colors.orange.shade700 : context.textSub,
                  ),
                ),
              ],
              if (widget.helperActionLabel != null && widget.onHelperTap != null)
                GestureDetector(
                  onTap: widget.onHelperTap,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'Open ${widget.helperActionLabel} →',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: context.rSpace(112).clamp(96.0, 146.0),
          child: TextField(
            controller: _ctrl,
            focusNode: _focus,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,]'))],
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: showWarn ? Colors.orange.shade700 : context.text,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
              prefixText: '₹ ',
              prefixStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textSub,
              ),
              filled: true,
              fillColor: context.bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: context.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: context.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Color(0xFF059669), width: 1.5),
              ),
            ),
            onChanged: _onTextChanged,
          ),
        ),
      ],
    );
  }
}
