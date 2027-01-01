import 'package:flutter/material.dart';
import '../widgets/slider_input_card.dart';
import '../widgets/calculator_info_section.dart';
import '../widgets/banner_ad_widget.dart';
import '../utils/app_theme.dart';
import '../utils/app_settings.dart';
import '../utils/save_calculation_helper.dart';
import '../widgets/share_btn.dart';
import '../utils/financial_math.dart';

class APSCalculatorScreen extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  const APSCalculatorScreen({super.key, this.initialData});
  @override
  State<APSCalculatorScreen> createState() => _APSCalculatorScreenState();
}

class _APSCalculatorScreenState extends State<APSCalculatorScreen> {
  double _age = 30;
  double _pensionAmount = 3000; // 1000, 2000, 3000, 4000, 5000

  static const Color _accent = Color(0xFF059669);

  // ── FIX FIN-06: Full 23-tier PFRDA APY Master Contribution Schedule ──
  //
  // BEFORE (INCORRECT): Coarse 6-bracket step-down lookup.
  //   Age 24 for ₹5,000 pension → picked age-20 bracket → ₹248/mo.
  //   Correct statutory rate: ₹346/mo (-28.3% understatement).
  //
  // AFTER (CORRECT): Complete 23-age official PFRDA Master Contribution Schedule
  //   for ages 18–40 across all 5 guaranteed pension tiers (1K–5K).
  //   Source: PFRDA.org.in / APY-FAQs / jansuraksha.gov.in (verified 2024).
  double get _monthlyContribution => FinancialMath.getApyMonthlyContribution(
        ageDouble: _age,
        pensionAmount: _pensionAmount,
      );

  double get _totalContribution => _monthlyContribution * 12 * (60 - _age);
  double get _spousePension => _pensionAmount;
  double get _nomineeLumpsum => _pensionAmount == 1000 ? 170000 : _pensionAmount == 2000 ? 340000 : _pensionAmount == 3000 ? 510000 : _pensionAmount == 4000 ? 680000 : 850000;


  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    if (d != null) {
      if (d['age'] is num) _age = (d['age'] as num).toDouble();
      if (d['pensionAmount'] is num) _pensionAmount = (d['pensionAmount'] as num).toDouble();
    }
  }

  void _saveCalculation() {
    SaveCalculationHelper.showSaveDialog(
      context,
      type: 'APS Calculator',
      inputs: {'age': _age, 'pensionAmount': _pensionAmount},
      resultSummary: 'Monthly: ₹${_monthlyContribution.toInt()} | Pension: ₹${_pensionAmount.toInt()}/mo',
      accentColor: _accent,
    );
  }

  void _shareCalculation() {
    ShareBtn.shareResult(
      type: 'APS Calculator',
      inputs: {'age': _age, 'pensionAmount': _pensionAmount},
      resultSummary: 'Monthly: ₹${_monthlyContribution.toInt()} | Pension: ₹${_pensionAmount.toInt()}/mo',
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
          title: Text('APS Calculator', style: TextStyle(color: context.text, fontSize: 18, fontWeight: FontWeight.w500)),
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
    decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF059669), Color(0xFF10B981)])),
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Guaranteed Monthly Pension (at age 60)', style: TextStyle(color: Colors.white70, fontSize: 12)),
      const SizedBox(height: 4),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
        child: RichText(text: TextSpan(children: [
          const TextSpan(text: '₹ ', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w500, height: 1.6)),
          TextSpan(text: AppSettings.instance.formatNumber(_pensionAmount), style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const TextSpan(text: ' /month', style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w500, height: 2.4)),
        ]))),
      const SizedBox(height: 16),
      Row(children: [
        _stat('Your\nContribution', '₹${_monthlyContribution.toInt()}/mo'),
        _vDiv(), _stat('Spouse\nPension', '₹${_pensionAmount.toInt()}/mo'),
        _vDiv(), _stat('Nominee\nReturn', AppSettings.instance.formatShort(_nomineeLumpsum)),
      ]),
    ]),
  );

  Widget _stat(String l, String v) => Expanded(child: Column(children: [
    Text(l, style: const TextStyle(color: Colors.white60, fontSize: 10), textAlign: TextAlign.center), const SizedBox(height: 2),
    Text(v, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
  ]));
  Widget _vDiv() => Container(width: 1, height: 32, color: Colors.white.withOpacity(0.2), margin: const EdgeInsets.symmetric(horizontal: 4));

  Widget _sliders() => Padding(padding: const EdgeInsets.all(16), child: Column(children: [
    SliderInputCard(label: 'Your Age', value: _age, min: 18, max: 40, divisions: 22, color: _accent, minLabel: '18', maxLabel: '40', suffix: ' yrs', onChanged: (v) => setState(() => _age = v)),
    const SizedBox(height: 12),
    SliderInputCard(label: 'Desired Monthly Pension (₹)', value: _pensionAmount, min: 1000, max: 5000, divisions: 4, color: const Color(0xFF6366F1), minLabel: '₹1K', maxLabel: '₹5K', isRupee: true, onChanged: (v) => setState(() => _pensionAmount = v)),
  ]));

  Widget _breakdown() {
    final rows = [
      ('Your age', '${_age.toInt()} years', context.text),
      ('Desired pension', '₹ ${_pensionAmount.toInt()}/month', context.text),
      ('Monthly contribution', '₹ ${_monthlyContribution.toInt()}', _accent),
      ('Contribution years', '${(60 - _age).toInt()} years (till age 60)', context.text),
      ('Total contribution', AppSettings.instance.formatRupee(_totalContribution, noDecimals: true), context.text),
      ('Govt co-contribution', 'Only for 2015-16 joiners (discontinued for new)', context.textSub),
      ('Spouse pension', '₹ ${_pensionAmount.toInt()}/month (after subscriber)', const Color(0xFF059669)),
      ('Nominee lumpsum', AppSettings.instance.formatRupee(_nomineeLumpsum, noDecimals: true), const Color(0xFF059669)),
    ];
    return Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: context.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('APS Breakdown', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.text)),
        const SizedBox(height: 10),
        ...rows.map((r) => Container(padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.border))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: Text(r.$1, style: TextStyle(fontSize: 12, color: context.textSub))),
            Flexible(child: Text(r.$2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: r.$3), textAlign: TextAlign.right)),
          ]),
        )),
      ]),
    ));
  }

  Widget _infoSection() => CalculatorInfoSection(title: 'About APS', accentColor: _accent, items: const [
    InfoItem(icon: Icons.help_outline_rounded, title: 'What is Atal Pension Scheme?', blocks: [
      InfoBlock.paragraph('Atal Pension Scheme (APS/APY) is a government pension scheme for unorganized sector workers. It guarantees a fixed monthly pension of ₹1,000 to ₹5,000 starting at age 60.'),
    ]),
    InfoItem(icon: Icons.lightbulb_rounded, title: 'Key Features', blocks: [
      InfoBlock.bullets([
        'Age: 18-40 years can join (income tax payers barred since Oct 1, 2022)',
        'Fixed pension: ₹1,000 to ₹5,000/month',
        '50% Govt co-contribution applied only to non-taxpayers who joined Jun 2015–Mar 2016 (for 5 years)',
        'Tax benefit under Section 80CCD / s.124 (Old Regime)',
        'Same pension continues for spouse after death',
        'Nominee gets lumpsum corpus amount',
      ]),
    ]),
  ]);
}
