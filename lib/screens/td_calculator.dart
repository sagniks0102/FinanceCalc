import 'dart:math';
import 'package:flutter/material.dart';
import '../widgets/slider_input_card.dart';
import '../widgets/calculator_info_section.dart';
import '../widgets/banner_ad_widget.dart';
import '../utils/app_theme.dart';
import '../utils/app_settings.dart';
import '../utils/save_calculation_helper.dart';
import '../widgets/share_btn.dart';

class TDCalculatorScreen extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  const TDCalculatorScreen({super.key, this.initialData});
  @override
  State<TDCalculatorScreen> createState() => _TDCalculatorScreenState();
}

class _TDCalculatorScreenState extends State<TDCalculatorScreen> {
  double _principal = 100000;
  double _rate = 7.5;
  double _years = 5;

  static const Color _accent = Color(0xFF7C3AED);

  // Post Office TD: compounded quarterly
  double get _maturity {
    final n = 4 * _years;
    final r = _rate / 100 / 4;
    return _principal * pow(1 + r, n);
  }
  double get _interest => _maturity - _principal;


  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    if (d != null) {
      if (d['principal'] is num) _principal = (d['principal'] as num).toDouble();
      if (d['rate'] is num) _rate = (d['rate'] as num).toDouble();
      if (d['years'] is num) _years = (d['years'] as num).toDouble();
    }
  }

  void _saveCalculation() {
    SaveCalculationHelper.showSaveDialog(
      context,
      type: 'TD Calculator',
      inputs: {'principal': _principal, 'rate': _rate, 'years': _years},
      resultSummary: 'Maturity: ${AppSettings.instance.formatShort(_maturity)} | Interest: ${AppSettings.instance.formatShort(_interest)}',
      accentColor: _accent,
    );
  }

  void _shareCalculation() {
    ShareBtn.shareResult(
      type: 'TD Calculator',
      inputs: {'principal': _principal, 'rate': _rate, 'years': _years},
      resultSummary: 'Maturity: ${AppSettings.instance.formatShort(_maturity)} | Interest: ${AppSettings.instance.formatShort(_interest)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettings.instance.updateListener,
      builder: (_, __) => Scaffold(
        backgroundColor: context.bg,
        appBar: AppBar(backgroundColor: context.bg, elevation: 0,
          leading: GestureDetector(onTap: () => Navigator.maybePop(context),
            child: Container(margin: const EdgeInsets.all(8), decoration: BoxDecoration(color: context.text.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(Icons.arrow_back, color: context.text, size: 20))),
          title: Text('Time Deposit Calculator', style: TextStyle(color: context.text, fontSize: 18, fontWeight: FontWeight.w500)),
        actions: [SaveCalculationHelper.appBarAction(context, onPressed: _saveCalculation), ShareBtn(onPressed: _shareCalculation)], ),
        body: GestureDetector(onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(child: Column(children: [
            _resultCard(), _sliders(), _breakdown(),
            const SizedBox(height: 16), _infoSection(), const SizedBox(height: 24),
          ])),
        ),
        bottomNavigationBar: const BannerAdWidget(),
      ),
    );
  }

  Widget _resultCard() => Container(
    decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF8B5CF6)])),
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Maturity Amount', style: TextStyle(color: Colors.white70, fontSize: 12)),
      const SizedBox(height: 4),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
        child: RichText(text: TextSpan(children: [
          const TextSpan(text: '₹ ', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w500, height: 1.6)),
          TextSpan(text: AppSettings.instance.formatNumber(_maturity), style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
        ]))),
      const SizedBox(height: 16),
      Row(children: [
        _stat('Principal', AppSettings.instance.formatShort(_principal)),
        _vDiv(), _stat('Interest', AppSettings.instance.formatShort(_interest)),
        _vDiv(), _stat('Rate', '${_rate.toStringAsFixed(1)}%'),
      ]),
    ]),
  );

  Widget _stat(String l, String v) => Expanded(child: Column(children: [
    Text(l, style: const TextStyle(color: Colors.white60, fontSize: 10)), const SizedBox(height: 2),
    Text(v, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
  ]));
  Widget _vDiv() => Container(width: 1, height: 32, color: Colors.white.withOpacity(0.2), margin: const EdgeInsets.symmetric(horizontal: 4));

  static const Map<int, double> _officialRates = {
    1: 6.9,
    2: 7.0,
    3: 7.1,
    5: 7.5,
  };

  void _selectTenure(int years) {
    setState(() {
      _years = years.toDouble();
      _rate = _officialRates[years] ?? _rate;
    });
  }

  Widget _sliders() => Padding(padding: const EdgeInsets.all(16), child: Column(children: [
    SliderInputCard(label: 'Deposit Amount', value: _principal, min: 1000, max: 5000000, divisions: 199, color: _accent, minLabel: '₹1K', maxLabel: '₹50L', isRupee: true, onChanged: (v) => setState(() => _principal = v)),
    const SizedBox(height: 12),
    SliderInputCard(label: 'Interest Rate (% p.a.)', value: _rate, min: 5, max: 12, divisions: 70, color: const Color(0xFF059669), minLabel: '5%', maxLabel: '12%', suffix: '%', isDecimal: true, onChanged: (v) => setState(() => _rate = v)),
    const SizedBox(height: 12),
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tenure (Years)', style: TextStyle(fontSize: 12, color: context.textSub)),
          const SizedBox(height: 10),
          Row(
            children: _officialRates.keys.map((y) {
              final selected = _years.toInt() == y;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: y == 5 ? 0 : 8),
                  child: GestureDetector(
                    onTap: () => _selectTenure(y),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected ? const Color(0xFF6366F1) : context.bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? const Color(0xFF6366F1) : context.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$y yr${y > 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : context.textSub,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    ),
  ]));

  Widget _breakdown() {
    final rows = [
      ('Deposit amount', AppSettings.instance.formatRupee(_principal, noDecimals: true), context.text),
      ('Interest rate', '${_rate.toStringAsFixed(1)}% p.a. (compounded quarterly)', context.text),
      ('Tenure', '${_years.toInt()} year(s)', context.text),
      ('Interest earned', AppSettings.instance.formatRupee(_interest, noDecimals: true), const Color(0xFF7C3AED)),
      ('Maturity value', AppSettings.instance.formatRupee(_maturity, noDecimals: true), const Color(0xFF059669)),
    ];
    return Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: context.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('TD Breakdown', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.text)),
        const SizedBox(height: 10),
        ...rows.map((r) => Container(padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.border))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: Text(r.$1, style: TextStyle(fontSize: 12, color: context.textSub))),
            Text(r.$2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: r.$3)),
          ]),
        )),
      ]),
    ));
  }

  Widget _infoSection() => CalculatorInfoSection(title: 'About Time Deposit', accentColor: _accent, items: const [
    InfoItem(icon: Icons.help_outline_rounded, title: 'What is Post Office TD?', blocks: [
      InfoBlock.paragraph('Post Office Time Deposit is similar to a bank FD. You deposit a lump sum for a fixed tenure (1, 2, 3, or 5 years) and earn interest compounded quarterly, payable annually.'),
    ]),
    InfoItem(icon: Icons.lightbulb_rounded, title: 'Key Features', blocks: [
      InfoBlock.bullets([
        'Available only in 1, 2, 3, and 5 year tenures (no 4-year TD)',
        'Min deposit: ₹1,000, no maximum limit',
        'Interest compounded quarterly and payable annually',
        '5-year TD qualifies for Section 80C / s.123 tax benefit (Old Regime)',
        'Premature withdrawal allowed after 6 months',
        'Q4 FY 2026-27 rates: 6.9% (1yr), 7.0% (2yr), 7.1% (3yr), 7.5% (5yr)',
      ]),
    ]),
  ]);
}
