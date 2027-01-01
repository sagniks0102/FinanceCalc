import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../widgets/slider_input_card.dart';
import '../widgets/calculator_info_section.dart';
import '../widgets/breakdown_table.dart';
import '../widgets/banner_ad_widget.dart';
import '../utils/ad_helper.dart';
import '../utils/app_theme.dart';
import '../utils/app_translations.dart';
import '../utils/app_settings.dart';
import '../utils/save_calculation_helper.dart';
import '../widgets/share_btn.dart';

class FDCalculatorScreen extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  const FDCalculatorScreen({super.key, this.initialData});

  @override
  State<FDCalculatorScreen> createState() => _FDCalculatorScreenState();
}

enum _FdType {
  cumulative('Cumulative/Reinvestment'),
  quarterlyPayout('Quarterly Payout'),
  monthlyPayout('Monthly Payout'),
  yearlyPayout('Yearly Payout'),
  halfYearlyPayout('Half Yearly Payout'),
  simpleInterest('Simple Interest');

  final String label;
  const _FdType(this.label);

  bool get isPayout =>
      this == _FdType.quarterlyPayout ||
      this == _FdType.monthlyPayout ||
      this == _FdType.yearlyPayout ||
      this == _FdType.halfYearlyPayout;
}

enum _TenureUnit {
  years('Years'),
  months('Months'),
  days('Days');

  final String label;
  const _TenureUnit(this.label);
}

class _FDCalculatorScreenState extends State<FDCalculatorScreen> {
  double _principal = 100000;
  double _rate = 7.0;
  double _tenureValue = 12;
  _TenureUnit _tenureUnit = _TenureUnit.months;
  _FdType _fdType = _FdType.cumulative;

  static const Color _accent = Color(0xFF14B8A6);
  static const Color _accent2 = Color(0xFF2DD4BF);

  /// Tenure converted to years regardless of selected radio unit.
  double get _tenureYears {
    switch (_tenureUnit) {
      case _TenureUnit.years:
        return _tenureValue;
      case _TenureUnit.months:
        return _tenureValue / 12.0;
      case _TenureUnit.days:
        return _tenureValue / 365.0;
    }
  }

  double get _totalInterest {
    final t = _tenureYears;
    final r = _rate / 100.0;
    if (_fdType == _FdType.cumulative) {
      return _principal * pow(1 + r / 4.0, 4.0 * t) - _principal;
    }
    // Simple interest & non-cumulative payout FDs: interest = P * r * t
    return _principal * r * t;
  }

  double get _maturity => _principal + _totalInterest;

  double get _interest => _totalInterest;

  double get _interestFraction =>
      _maturity > 0 ? (_interest / _maturity).clamp(0.0, 1.0) : 0.0;

  double? get _periodicPayout {
    final r = _rate / 100.0;
    switch (_fdType) {
      case _FdType.monthlyPayout:
        return _principal * r / 12.0;
      case _FdType.quarterlyPayout:
        return _principal * r / 4.0;
      case _FdType.halfYearlyPayout:
        return _principal * r / 2.0;
      case _FdType.yearlyPayout:
        return _principal * r;
      case _FdType.cumulative:
      case _FdType.simpleInterest:
        return null;
    }
  }

  String get _payoutPeriodLabel {
    switch (_fdType) {
      case _FdType.monthlyPayout:
        return 'Monthly payout'.tr;
      case _FdType.quarterlyPayout:
        return 'Quarterly payout'.tr;
      case _FdType.halfYearlyPayout:
        return 'Half-yearly payout'.tr;
      case _FdType.yearlyPayout:
        return 'Yearly payout'.tr;
      case _FdType.cumulative:
      case _FdType.simpleInterest:
        return '';
    }
  }

  String get _tenureSummary {
    final v = _tenureValue.round();
    switch (_tenureUnit) {
      case _TenureUnit.years:
        return '$v ${v == 1 ? 'year' : 'years'}';
      case _TenureUnit.months:
        return '$v ${v == 1 ? 'month' : 'months'}';
      case _TenureUnit.days:
        return '$v ${v == 1 ? 'day' : 'days'}';
    }
  }

  void _onTenureUnitChanged(_TenureUnit nextUnit) {
    if (nextUnit == _tenureUnit) return;
    final years = _tenureYears;
    double converted;
    switch (nextUnit) {
      case _TenureUnit.years:
        converted = years.clamp(1.0, 30.0);
        converted = converted.roundToDouble();
        break;
      case _TenureUnit.months:
        converted = (years * 12.0).clamp(1.0, 120.0);
        converted = converted.roundToDouble();
        break;
      case _TenureUnit.days:
        converted = (years * 365.0).clamp(7.0, 3650.0);
        converted = converted.roundToDouble();
        break;
    }
    setState(() {
      _tenureUnit = nextUnit;
      _tenureValue = converted;
    });
  }

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    if (d != null) {
      if (d['principal'] is num) _principal = (d['principal'] as num).toDouble();
      if (d['rate'] is num) _rate = (d['rate'] as num).toDouble();
      if (d['tenureValue'] is num) _tenureValue = (d['tenureValue'] as num).toDouble();
      if (d['tenureUnit'] is String) {
        _tenureUnit = _TenureUnit.values.firstWhere(
          (e) => e.name == d['tenureUnit'],
          orElse: () => _TenureUnit.months,
        );
      }
      if (d['fdType'] is String) {
        _fdType = _FdType.values.firstWhere(
          (e) => e.name == d['fdType'],
          orElse: () => _FdType.cumulative,
        );
      }
    }
  }

  void _saveCalculation() {
    SaveCalculationHelper.showSaveDialog(
      context,
      type: 'FD Calculator',
      inputs: {
        'principal': _principal,
        'rate': _rate,
        'tenureValue': _tenureValue,
        'tenureUnit': _tenureUnit.name,
        'fdType': _fdType.name,
      },
      resultSummary:
          'Maturity: ${AppSettings.instance.formatShort(_maturity)} | Interest: ${AppSettings.instance.formatShort(_interest)}',
      accentColor: _accent,
    );
  }

  void _shareCalculation() {
    ShareBtn.shareResult(
      type: 'FD Calculator',
      inputs: {
        'principal': _principal,
        'rate': _rate,
        'tenureValue': _tenureValue,
        'tenureUnit': _tenureUnit.name,
        'fdType': _fdType.name,
      },
      resultSummary: 'Maturity: ${AppSettings.instance.formatShort(_maturity)} | Interest: ${AppSettings.instance.formatShort(_interest)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettings.instance.updateListener,
      builder: (_, __) => Scaffold(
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
            'FD Calculator'.tr,
            style: TextStyle(color: context.text, fontSize: 18, fontWeight: FontWeight.w500),
          ),
          actions: [
            SaveCalculationHelper.appBarAction(context, onPressed: _saveCalculation), ShareBtn(onPressed: _shareCalculation),
          ],
        ),
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            child: Column(children: [
              _resultCard(),
              _sliders(),
              _freqSelector(),
              _breakdown(),
              const SizedBox(height: 12),
              _amortizationTable(),
              const SizedBox(height: 16),
              _infoSection(),
              const SizedBox(height: 24),
            ]),
          ),
        ),
        bottomNavigationBar: const BannerAdWidget(),
      ),
    );
  }

  Widget _resultCard() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
          begin: Alignment.topLeft, end: Alignment.bottomRight)),
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Maturity Amount'.tr, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: RichText(
          text: TextSpan(
            children: [
              const TextSpan(
                text: '₹ ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w500,
                  height: 1.6,
                ),
              ),
              TextSpan(
                text: AppSettings.instance.formatNumber(_maturity),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              TextSpan(
                text: '  (${AppSettings.instance.formatShortWord(_maturity)})',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 2.4,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(children: [
        _stat('Principal'.tr, AppSettings.instance.formatShort(_principal)),
        _vDiv(), _stat('Interest Earned'.tr, AppSettings.instance.formatShort(_interest)),
        _vDiv(), _stat('Rate'.tr, '${_rate.toStringAsFixed(1)}%'),
      ]),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(width: 90, height: 90, child: Stack(alignment: Alignment.center, children: [
          CustomPaint(size: const Size(90, 90),
              painter: _FDDonut(fraction: _interestFraction,
                  c1: Colors.white, c2: const Color(0xFF99F6E4))),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${(_interestFraction * 100).toStringAsFixed(0)}%',
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
            Text('interest'.tr, style: const TextStyle(color: Colors.white60, fontSize: 9)),
          ]),
        ])),
        const SizedBox(width: 20),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lgd(Colors.white, 'Principal'.tr),
          const SizedBox(height: 8),
          _lgd(const Color(0xFF99F6E4), 'Interest earned'.tr),
        ]),
      ]),
    ]),
  );

  Widget _stat(String l, String v) => Expanded(child: Column(children: [
    Text(l, style: const TextStyle(color: Colors.white60, fontSize: 10)),
    const SizedBox(height: 2),
    Text(v, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
  ]));

  Widget _vDiv() => Container(width: 1, height: 32,
      color: Colors.white.withOpacity(0.2), margin: const EdgeInsets.symmetric(horizontal: 4));

  Widget _lgd(Color c, String l) => Row(children: [
    Container(width: 10, height: 10,
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 8),
    Text(l, style: const TextStyle(color: Colors.white70, fontSize: 11)),
  ]);

  Widget _sliders() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(children: [
      SliderInputCard(
        label: 'Principal Amount'.tr,
        value: _principal, min: 1000, max: 5000000, divisions: 99,
        color: _accent, minLabel: '₹1K', maxLabel: '₹50L',
        isRupee: true,
        onChanged: (v) => setState(() => _principal = v),
      ),
      const SizedBox(height: 12),
      SliderInputCard(
        label: 'Annual Interest Rate'.tr,
        value: _rate, min: 1, max: 15, divisions: 140,
        color: _accent2, minLabel: '1%', maxLabel: '15%',
        suffix: '%', isDecimal: true,
        onChanged: (v) => setState(() => _rate = v),
      ),
      const SizedBox(height: 12),
      _tenureUnitSelector(),
      const SizedBox(height: 12),
      _tenureSlider(),
    ]),
  );

  Widget _tenureUnitSelector() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: context.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: context.border),
    ),
    child: RadioGroup<_TenureUnit>(
      groupValue: _tenureUnit,
      onChanged: (v) {
        if (v != null) _onTenureUnitChanged(v);
      },
      child: Row(
        children: _TenureUnit.values.map((unit) {
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _onTenureUnitChanged(unit),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Radio<_TenureUnit>(
                    value: unit,
                    activeColor: _accent,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  Flexible(
                    child: Text(
                      unit.label.tr,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: _tenureUnit == unit
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: _tenureUnit == unit
                            ? context.text
                            : context.textSub,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );

  Widget _tenureSlider() {
    switch (_tenureUnit) {
      case _TenureUnit.years:
        return SliderInputCard(
          key: const ValueKey('fd_tenure_years'),
          label: 'Tenure (Years)'.tr,
          value: _tenureValue.clamp(1, 30),
          min: 1,
          max: 30,
          divisions: 29,
          color: const Color(0xFF6366F1),
          minLabel: '1 yr',
          maxLabel: '30 yr',
          suffix: ' yr',
          onChanged: (v) => setState(() => _tenureValue = v),
        );
      case _TenureUnit.months:
        return SliderInputCard(
          key: const ValueKey('fd_tenure_months'),
          label: 'Tenure (Months)'.tr,
          value: _tenureValue.clamp(1, 120),
          min: 1,
          max: 120,
          divisions: 119,
          color: const Color(0xFF6366F1),
          minLabel: '1 mo',
          maxLabel: '120 mo',
          suffix: ' mo',
          onChanged: (v) => setState(() => _tenureValue = v),
        );
      case _TenureUnit.days:
        return SliderInputCard(
          key: const ValueKey('fd_tenure_days'),
          label: 'Tenure (Days)'.tr,
          value: _tenureValue.clamp(7, 3650),
          min: 7,
          max: 3650,
          divisions: 364,
          color: const Color(0xFF6366F1),
          minLabel: '7 d',
          maxLabel: '3650 d',
          suffix: ' d',
          onChanged: (v) => setState(() => _tenureValue = v),
        );
    }
  }

  Widget _freqSelector() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Type of Fixed Deposit'.tr,
            style: TextStyle(fontSize: 12, color: context.textSub)),
        const SizedBox(height: 10),
        DropdownButtonFormField<_FdType>(
          initialValue: _fdType,
          isExpanded: true,
          dropdownColor: context.card,
          iconEnabledColor: _accent,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: context.text,
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            filled: true,
            fillColor: context.bg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _accent, width: 1.5),
            ),
          ),
          items: _FdType.values
              .map((type) => DropdownMenuItem<_FdType>(
                    value: type,
                    child: Text(type.label),
                  ))
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => _fdType = val);
          },
        ),
      ]),
    ),
  );

  Widget _breakdown() {
    final payout = _periodicPayout;
    final rows = [
      ('Type of FD'.tr, _fdType.label, context.text),
      ('Principal amount'.tr, AppSettings.instance.formatRupee(_principal, noDecimals: true), context.text),
      ('Total investment period'.tr, _tenureSummary, context.text),
      if (payout != null)
        (_payoutPeriodLabel, AppSettings.instance.formatRupee(payout, noDecimals: true), _accent),
      ('Interest earned'.tr, AppSettings.instance.formatRupee(_interest, noDecimals: true), const Color(0xFF059669)),
      (
        _fdType.isPayout ? 'Total value (P + Interest)'.tr : 'Maturity amount'.tr,
        AppSettings.instance.formatRupee(_maturity, noDecimals: true),
        const Color(0xFF059669)
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        decoration: BoxDecoration(color: context.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('FD Breakdown'.tr,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.text)),
          const SizedBox(height: 10),
          ...rows.map((r) => Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: context.border))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Flexible(child: Text(r.$1, style: TextStyle(fontSize: 12, color: context.textSub))),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  r.$2,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: r.$3),
                ),
              ),
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _amortizationTable() {
    final int totalMonths = max(1, (_tenureYears * 12.0).ceil());
    final double r = _rate / 100.0;
    double balance = _principal;

    const monthNames = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final now = DateTime.now();

    final Map<int, List<Map<String, dynamic>>> byYear = {};
    for (int i = 0; i < totalMonths; i++) {
      final date = DateTime(now.year, now.month + i);
      final prevBalance = balance;
      final elapsedYears = min(_tenureYears, (i + 1) / 12.0);

      if (_fdType == _FdType.cumulative) {
        balance = _principal * pow(1 + r / 4.0, 4.0 * elapsedYears);
      } else {
        balance = _principal + _principal * r * elapsedYears;
      }
      final interest = balance - prevBalance;

      byYear.putIfAbsent(date.year, () => []).add({
        'monthName': monthNames[date.month - 1],
        'interest': interest,
        'balance': balance,
      });
    }

    return BreakdownTable(
      title: 'Growth Details (Yearly/Monthly)',
      accentColor: _accent,
      columns: [
        BreakdownColumn(title: 'Month', color: context.textSub, key: 'monthName', align: TextAlign.left, width: 44),
        BreakdownColumn(title: 'Interest', color: _accent2, key: 'interest'),
        BreakdownColumn(title: 'Balance', color: context.textSub, key: 'balance', align: TextAlign.right),
      ],
      byYear: byYear,
    );
  }

  Widget _infoSection() => CalculatorInfoSection(
    title: 'About FD Calculator',
    accentColor: const Color(0xFF14B8A6),
    items: const [
      InfoItem(
        icon: Icons.help_outline_rounded,
        title: 'What is a Fixed Deposit?',
        blocks: [
          InfoBlock.paragraph(
            'A Fixed Deposit (FD) is a financial instrument offered by banks and NBFCs where you deposit a lump sum for a fixed period at a predetermined interest rate. '
            'It is one of the safest investment options in India, backed by DICGC insurance up to ₹5 lakh.',
          ),
        ],
      ),
      InfoItem(
        icon: Icons.functions_rounded,
        title: 'How is FD maturity calculated?',
        blocks: [
          InfoBlock.formula(
            'Maturity = P × (1 + r/n)^(n×t)\n\n'
            'P = Principal amount\n'
            'r = Annual interest rate (decimal)\n'
            'n = Compounding frequency per year\n'
            't = Tenure in years',
          ),
          InfoBlock.tip('Quarterly compounding gives slightly more than yearly compounding for the same rate. Always check the effective yield, not just the stated rate.'),
        ],
      ),
      InfoItem(
        icon: Icons.balance_rounded,
        title: 'Advantages & Risks',
        blocks: [
          InfoBlock.prosCons(
            pros: [
              'Guaranteed returns — not market-linked',
              'DICGC insured up to ₹5L per bank',
              'Flexible tenure from 7 days to 10 years',
              'Senior citizens get 0.25–0.50% extra rate',
              'Loan against FD available (up to 90%)',
            ],
            cons: [
              'Lower returns vs. equity over long term',
              'Interest is fully taxable as per income slab',
              'TDS deducted if interest > ₹50K/year (non-senior)',
              'Premature withdrawal penalty (0.5–1%)',
              'Returns may not beat inflation over long periods',
            ],
          ),
        ],
      ),
      InfoItem(
        icon: Icons.lightbulb_rounded,
        title: 'Smart Tips',
        blocks: [
          InfoBlock.bullets([
            'Ladder your FDs (e.g., 1yr + 2yr + 3yr) for liquidity and better average rates.',
            'Compare small finance banks — they often offer 0.5–1% higher rates than large banks.',
            'Senior citizens should always request the senior citizen rate before booking.',
            'Submit Form 15G/15H to avoid TDS if your total income is below the taxable limit.',
            'Reinvest maturity amount immediately to avoid losing compounding days.',
          ]),
        ],
      ),
      InfoItem(
        icon: Icons.receipt_long_rounded,
        title: 'Tax Information',
        blocks: [
          InfoBlock.bullets([
            'Interest from FD is fully taxable — added to income and taxed at your slab rate.',
            'TDS of 10% deducted if annual interest exceeds ₹50,000 (₹1,00,000 for senior citizens, Budget 2025).',
            'Tax-Saving FD (5-year lock-in): deduction up to ₹1.5L under Section 80C / s.123 (Old Regime).',
            'Tax-Saving FD interest is still taxable — only the principal qualifies for 80C.',
          ]),
        ],
      ),
    ],
  );
}

class _FDDonut extends CustomPainter {
  final double fraction;
  final Color c1, c2;
  const _FDDonut({required this.fraction, required this.c1, required this.c2});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r = size.width / 2 - 8;
    const sw = 12.0;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    canvas.drawArc(rect, 0, 2 * pi, false,
        Paint()..color = Colors.white.withOpacity(0.15)..style = PaintingStyle.stroke..strokeWidth = sw);
    final a1 = (1 - fraction) * 2 * pi;
    canvas.drawArc(rect, -pi / 2, a1, false,
        Paint()..color = c1..style = PaintingStyle.stroke..strokeWidth = sw..strokeCap = StrokeCap.round);
    canvas.drawArc(rect, -pi / 2 + a1, fraction * 2 * pi, false,
        Paint()..color = c2..style = PaintingStyle.stroke..strokeWidth = sw..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_FDDonut old) => old.fraction != fraction;
}
