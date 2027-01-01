import 'package:flutter_test/flutter_test.dart';
import 'package:emi_calculator/utils/financial_math.dart';
import 'package:emi_calculator/utils/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FIN-01: Income Tax New Regime (Budget FY 2024-25 / Finance (No. 2) Act 2024)', () {
    test('Income of ₹10,00,000 calculates exact statutory tax of ₹44,200', () {
      // Gross ₹10,00,000 - ₹75,000 std deduction = ₹9,25,000 taxable.
      // Slabs: 0-3L @ 0% (0), 3-7L @ 5% (20,000), 7-9.25L @ 10% (22,500).
      // Base tax = ₹42,500. Cess @ 4% = ₹1,700. Total = ₹44,200.
      final tax = FinancialMath.calculateIncomeTaxNewRegime(grossIncome: 1000000);
      expect(tax, closeTo(44200.0, 0.01));
    });

    test('Income of ₹12,00,000 calculates exact statutory tax of ₹71,500', () {
      // Gross ₹12,00,000 - ₹75,000 = ₹11,25,000 taxable.
      // Slabs: 0-3L: 0, 3-7L: 20k, 7-10L: 30k, 10-11.25L @ 15%: 18,750.
      // Base tax = ₹68,750. Cess @ 4% = ₹2,750. Total = ₹71,500.
      final tax = FinancialMath.calculateIncomeTaxNewRegime(grossIncome: 1200000);
      expect(tax, closeTo(71500.0, 0.01));
    });

    test('Section 87A rebate applies when taxable income <= ₹7,00,000', () {
      // Gross ₹7,50,000 - ₹75,000 std deduction = ₹6,75,000 taxable <= ₹7,00,000 -> Tax is ₹0.
      final tax1 = FinancialMath.calculateIncomeTaxNewRegime(grossIncome: 750000);
      expect(tax1, equals(0.0));

      // Gross ₹7,75,000 - ₹75,000 std deduction = ₹7,00,000 taxable -> Tax is ₹0.
      final tax2 = FinancialMath.calculateIncomeTaxNewRegime(grossIncome: 775000);
      expect(tax2, equals(0.0));
    });

    test('Marginal relief u/s 87A prevents tax spike just above ₹7,00,000 taxable income', () {
      // Gross ₹7,85,000 - ₹75,000 std deduction = ₹7,10,000 taxable.
      // Unrelieved base slab tax: 20,000 (3-7L) + 1,000 (10% on 10k) = ₹21,000.
      // Income exceeding ₹7,00,000 is only ₹10,000.
      // Relief caps base tax at excess income (₹10,000). Total tax = 10,000 * 1.04 = ₹10,400.
      final tax = FinancialMath.calculateIncomeTaxNewRegime(grossIncome: 785000);
      expect(tax, closeTo(10400.0, 0.01));
    });
  });

  group('FIN-02 & FIN-10: Step-Up SIP and Boundary Cases', () {
    test('Step-Up SIP calculates true monthly compound recurrence (NOT overlapping annuities)', () {
      // Monthly=₹5,00, Rate=12%, 2 years, Step-Up=10%.
      // True simulated FV = ₹1,42,620.66.
      // Old buggy code calculated ₹2,06,666 (+45.7% inflation).
      final result = FinancialMath.calculateStepUpSip(
        monthlyInvestment: 5000,
        annualRate: 12,
        years: 2,
        stepUpPercent: 10,
      );
      expect(result.maturity, closeTo(142620.66, 0.05));
      expect(result.invested, equals(126000.0)); // 5000*12 + 5500*12
      expect(result.gains, closeTo(16620.66, 0.05));
    });

    test('Standard SIP (0% step-up) matches annuity-due formula', () {
      // Monthly=₹5,000, Rate=12%, 10 years (120 months).
      // Annuity-due FV = ₹11,61,695.38.
      final result = FinancialMath.calculateStepUpSip(
        monthlyInvestment: 5000,
        annualRate: 12,
        years: 10,
        stepUpPercent: 0,
      );
      expect(result.maturity, closeTo(1161695.38, 1.0));
      expect(result.invested, equals(600000.0));
    });

    test('Rate = 0% boundary condition returns exact invested sum without NaN (FIN-10)', () {
      final result = FinancialMath.calculateStepUpSip(
        monthlyInvestment: 5000,
        annualRate: 0,
        years: 10,
        stepUpPercent: 0,
      );
      expect(result.maturity.isNaN, isFalse);
      expect(result.maturity, equals(600000.0));
      expect(result.invested, equals(600000.0));
      expect(result.gains, equals(0.0));
    });
  });

  group('FIN-03: Systematic Withdrawal Plan (SWP) Corpus Exhaustion', () {
    test('Exhausted corpus caps total withdrawals and reports zero phantom earnings', () {
      // Initial Corpus=₹1,00,000, Monthly Withdrawal=₹10,00, Rate=8%, 10 years.
      // Corpus runs out at month 11. Total withdrawn = ₹1,03,129.28.
      // Old buggy code reported ₹12,00,000 withdrawn and ₹11,00,000 returns.
      final swp = FinancialMath.calculateSwp(
        initialCorpus: 100000,
        monthlyWithdrawal: 10000,
        annualRate: 8,
        years: 10,
      );
      expect(swp.isExhausted, isTrue);
      expect(swp.finalCorpus, equals(0.0));
      expect(swp.totalWithdrawn, closeTo(103129.28, 0.05));
      expect(swp.totalEarnings, closeTo(3129.28, 0.05));
    });

    test('Zero interest rate SWP drains exactly to corpus amount', () {
      final swp = FinancialMath.calculateSwp(
        initialCorpus: 50000,
        monthlyWithdrawal: 10000,
        annualRate: 0,
        years: 5,
      );
      expect(swp.isExhausted, isTrue);
      expect(swp.finalCorpus, equals(0.0));
      expect(swp.totalWithdrawn, equals(50000.0));
      expect(swp.totalEarnings, equals(0.0));
    });

    test('Sustainable SWP maintains corpus growth', () {
      // Initial Corpus=₹10,00,000, Withdrawal=₹5,000/mo, Rate=10%, 5 years.
      // Returns exceed withdrawal, corpus continues to grow.
      final swp = FinancialMath.calculateSwp(
        initialCorpus: 1000000,
        monthlyWithdrawal: 5000,
        annualRate: 10,
        years: 5,
      );
      expect(swp.isExhausted, isFalse);
      expect(swp.finalCorpus, greaterThan(1000000.0));
      expect(swp.totalWithdrawn, equals(300000.0)); // 5000 * 60
    });
  });

  group('FIN-04: Unified Pension Scheme (UPS)', () {
    test('Enforces statutory ₹10,000/mo minimum pension guarantee for service >= 10 yrs', () {
      // Basic Pay = ₹20,000, Service = 10 years.
      // Proportionate pension = (10/25) * 50% = 20% -> ₹4,000.
      // Statutory guarantee overrides and sets monthly pension to ₹10,000.
      final ups = FinancialMath.calculateUps(
        basicPay: 20000,
        currentAge: 30,
        retirementAge: 40,
      );
      expect(ups.yearsOfService, equals(10.0));
      expect(ups.pensionPercent, equals(20.0));
      expect(ups.monthlyPension, equals(10000.0));
      expect(ups.familyPension, equals(6000.0)); // 60% of guaranteed pension
    });

    test('Calculates full 50% pension and correct half-year gratuity for 30 yrs service', () {
      // Basic Pay = ₹50,000, Service = 30 years.
      // Pension = 50% of ₹50,000 = ₹25,000/mo.
      // Gratuity = Basic * (years * 2) * 0.10 = 50,000 * 60 * 0.1 = ₹3,00,000.
      // Old buggy code calculated ₹25,000 (off by factor of 12).
      final ups = FinancialMath.calculateUps(
        basicPay: 50000,
        currentAge: 30,
        retirementAge: 60,
      );
      expect(ups.yearsOfService, equals(30.0));
      expect(ups.pensionPercent, equals(50.0));
      expect(ups.monthlyPension, equals(25000.0));
      expect(ups.familyPension, equals(15000.0));
      expect(ups.lumpsumGratuity, equals(300000.0));
    });
  });

  group('FIN-05: PM Shram Yogi Maan-dhan (PM-SYM)', () {
    test('Enforces statutory 23-point Gazette schedule and ₹200 cap', () {
      expect(FinancialMath.getPmSymMonthlyContribution(18), equals(55.0));
      expect(FinancialMath.getPmSymMonthlyContribution(24), equals(76.0));
      expect(FinancialMath.getPmSymMonthlyContribution(30), equals(105.0));
      expect(FinancialMath.getPmSymMonthlyContribution(36), equals(160.0));
      expect(FinancialMath.getPmSymMonthlyContribution(40), equals(200.0)); // NOT ₹300!
    });
  });

  group('FIN-06: Atal Pension Yojana (APS/APY)', () {
    test('Implements exact official 23-tier PFRDA Master Schedule', () {
      // Age 24, desired pension ₹5,000 -> Official PFRDA rate is ₹346/mo (NOT ₹248).
      final contrib24 = FinancialMath.getApyMonthlyContribution(
        ageDouble: 24,
        pensionAmount: 5000,
      );
      expect(contrib24, equals(346.0));

      // Age 18, pension ₹1,000 -> ₹42
      expect(FinancialMath.getApyMonthlyContribution(ageDouble: 18, pensionAmount: 1000), equals(42.0));

      // Age 40, pension ₹5,000 -> ₹1,454
      expect(FinancialMath.getApyMonthlyContribution(ageDouble: 40, pensionAmount: 5000), equals(1454.0));
    });
  });

  group('FIN-07: Kisan Vikas Patra (KVP)', () {
    test('Calculates doubling period using annual compounding (115 months)', () {
      // Annual rate 7.5% -> (ln(2) / ln(1.075)) * 12 ≈ 115.01 months.
      // Old buggy code used quarterly compounding giving 111.95 months.
      final months = FinancialMath.calculateKvpMonthsToDouble(7.5);
      expect(months, closeTo(115.01, 0.05));
      expect((months / 12).floor(), equals(9)); // 9 years
      expect((months % 12).round(), equals(7)); // 7 months
    });
  });

  group('FIN-09: Capital Gains Tax (CGT)', () {
    test('Includes mandatory 4% Health & Education Cess on capital gains tax', () {
      // Equity LTCG: Purchase=₹5,00,000, Sale=₹8,00,000 (Gains=₹3,00,000), Holding=18 months.
      // Exemption: ₹1,25,000 u/s 112A.
      // Taxable gains: ₹1,75,000 @ 12.5% = ₹21,875.
      // Cess @ 4%: ₹875.
      // Total tax payable: ₹22,750 (NOT ₹21,875).
      final cgt = FinancialMath.calculateCgt(
        purchasePrice: 500000,
        salePrice: 800000,
        holdingMonths: 18,
        assetType: 'Equity',
      );
      expect(cgt.gains, equals(300000.0));
      expect(cgt.isLtcg, isTrue);
      expect(cgt.taxPayable, closeTo(22750.0, 0.01));
      expect(cgt.netProfit, closeTo(277250.0, 0.01));
    });

    test('Uses 12.5% LTCG (>24 mo) + 4% cess for Gold / Unlisted Debt', () {
      // Gain = ₹2,00,000, Holding = 30 mo -> LTCG @ 12.5% = ₹25,000 + 4% cess = ₹26,000.
      final cgt = FinancialMath.calculateCgt(
        purchasePrice: 300000,
        salePrice: 500000,
        holdingMonths: 30,
        assetType: 'Debt/Gold',
      );
      expect(cgt.gains, equals(200000.0));
      expect(cgt.isLtcg, isTrue);
      expect(cgt.taxPayable, closeTo(26000.0, 0.01));
      expect(cgt.netProfit, closeTo(174000.0, 0.01));
    });
  });

  group('FUN-01 & FUN-02: AppSettings Persistence and Number Formatting', () {
    test('Properly formats negative numbers without corrupted commas (FUN-02)', () {
      AppSettings.instance.numberFormat.value = 'indian';
      expect(AppSettings.instance.formatNumber(-100000), equals('-1,00,000.00'));
      expect(AppSettings.instance.formatNumber(-1234567), equals('-12,34,567.00'));

      AppSettings.instance.numberFormat.value = 'international';
      expect(AppSettings.instance.formatNumber(-100000), equals('-100,000.00'));
      expect(AppSettings.instance.formatNumber(-1234567), equals('-1,234,567.00'));
    });

    test('Settings persistence methods correctly update SharedPreferences (FUN-01)', () async {
      await AppSettings.instance.setLanguage('Hindi');
      await AppSettings.instance.setNumberFormat('international');
      await AppSettings.instance.setDecimalPlaces(3);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('language'), equals('Hindi'));
      expect(prefs.getString('number_format'), equals('international'));
      expect(prefs.getInt('decimal_places'), equals(3));
    });
  });
}
