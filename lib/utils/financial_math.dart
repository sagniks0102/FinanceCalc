import 'dart:math';

/// Canonical, immutable calculation result for Step-Up SIP.
class StepUpSipResult {
  final double maturity;
  final double invested;
  final double gains;

  const StepUpSipResult({
    required this.maturity,
    required this.invested,
    required this.gains,
  });
}

/// Centralized, audited financial mathematics library.
///
/// Implements verified mathematical algorithms complying with statutory
/// Indian Finance acts, Gazette schedules, and standard actuarial conventions.
class FinancialMath {
  FinancialMath._();

  // ──────────────────────────────────────────────────────────────────────────
  // 1. Step-Up SIP (FIN-02, FIN-10)
  // ──────────────────────────────────────────────────────────────────────────
  /// Calculates Step-up SIP maturity value using month-by-month compounding.
  ///
  /// Conforms to monthly annuity-due compounding convention:
  /// - Each month's deposit is made at the start of the month.
  /// - Monthly investment increases by [stepUpPercent]% after every 12 months.
  /// - If [annualRate] is 0%, returns exact sum of contributions without NaN.
  static StepUpSipResult calculateStepUpSip({
    required double monthlyInvestment,
    required double annualRate,
    required double years,
    required double stepUpPercent,
  }) {
    final totalMonths = (years * 12).toInt();
    if (totalMonths <= 0) {
      return const StepUpSipResult(maturity: 0, invested: 0, gains: 0);
    }

    final r = annualRate / 12 / 100;
    double balance = 0;
    double currentM = monthlyInvestment;
    double totalInvested = 0;

    for (int m = 0; m < totalMonths; m++) {
      if (m > 0 && m % 12 == 0) {
        currentM *= (1 + stepUpPercent / 100);
      }
      totalInvested += currentM;
      if (r == 0) {
        balance += currentM;
      } else {
        // Annuity-due convention: deposit at start of month earns interest for the month
        balance = (balance + currentM) * (1 + r);
      }
    }

    final gains = balance - totalInvested;
    return StepUpSipResult(
      maturity: balance,
      invested: totalInvested,
      gains: gains < 0 ? 0 : gains,
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 2. SWP: Systematic Withdrawal Plan (FIN-03)
  // ──────────────────────────────────────────────────────────────────────────
  /// Calculates SWP progression with corpus-exhaustion accounting.
  ///
  /// Withdrawals occur at the start of each month.
  /// If remaining balance is less than [monthlyWithdrawal], only the remaining
  /// balance is withdrawn, and the corpus is flagged as exhausted.
  /// Returns exact finalCorpus, totalWithdrawn, and net earnings.
  static ({
    double finalCorpus,
    double totalWithdrawn,
    double totalEarnings,
    bool isExhausted,
    int exhaustedMonth,
  }) calculateSwp({
    required double initialCorpus,
    required double monthlyWithdrawal,
    required double annualRate,
    required double years,
  }) {
    final totalMonths = (years * 12).toInt();
    final r = annualRate / 12 / 100;

    double balance = initialCorpus;
    double totalWithdrawn = 0;
    bool isExhausted = false;
    int exhaustedMonth = -1;

    for (int m = 1; m <= totalMonths; m++) {
      if (balance <= 0) {
        if (!isExhausted) {
          isExhausted = true;
          exhaustedMonth = m - 1;
        }
        break;
      }

      double w = monthlyWithdrawal;
      if (balance < w) {
        w = balance;
      }

      final interest = (balance - w) * r;
      balance = balance - w + interest;
      totalWithdrawn += w;

      if (balance <= 0) {
        balance = 0;
        if (!isExhausted) {
          isExhausted = true;
          exhaustedMonth = m;
        }
      }
    }

    final totalEarnings = (balance + totalWithdrawn - initialCorpus).clamp(0.0, double.infinity);

    return (
      finalCorpus: balance,
      totalWithdrawn: totalWithdrawn,
      totalEarnings: totalEarnings,
      isExhausted: isExhausted,
      exhaustedMonth: exhaustedMonth,
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 3. Unified Pension Scheme (UPS) (FIN-04)
  // ──────────────────────────────────────────────────────────────────────────
  /// Computes UPS benefits per Union Cabinet August 2024 notification:
  /// - Full 50% pension for service >= 25 years.
  /// - Proportionate pension for service 10-25 years: (years / 25) * 50%.
  /// - Enforces statutory minimum guaranteed pension of ₹10,000/mo for service >= 10 yrs.
  /// - Family pension = 60% of monthly pension.
  /// - Lump sum gratuity at superannuation: 1/10th of monthly emoluments
  ///   per completed 6 months (half-year) of service = basicPay * (years * 2) * 0.10.
  static ({
    double yearsOfService,
    double pensionPercent,
    double monthlyPension,
    double familyPension,
    double lumpsumGratuity,
  }) calculateUps({
    required double basicPay,
    required double currentAge,
    required double retirementAge,
  }) {
    final years = max(0.0, retirementAge - currentAge);

    if (years < 10) {
      final gratuity = basicPay * (years * 2) * 0.10;
      return (
        yearsOfService: years,
        pensionPercent: 0.0,
        monthlyPension: 0.0,
        familyPension: 0.0,
        lumpsumGratuity: gratuity,
      );
    }

    final pensionPercent = years >= 25 ? 50.0 : (years / 25.0 * 50.0);
    final calculatedPension = basicPay * (pensionPercent / 100.0);
    final guaranteedPension = max(calculatedPension, 10000.0);
    final familyPension = guaranteedPension * 0.60;
    final lumpsumGratuity = basicPay * (years * 2) * 0.10;

    return (
      yearsOfService: years,
      pensionPercent: pensionPercent,
      monthlyPension: guaranteedPension,
      familyPension: familyPension,
      lumpsumGratuity: lumpsumGratuity,
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 4. PM Shram Yogi Maan-dhan (PM-SYM) (FIN-05)
  // ──────────────────────────────────────────────────────────────────────────
  /// Returns official statutory monthly contribution under PM-SYM scheme.
  ///
  /// Source: Ministry of Labour & Employment Gazette Notification.
  /// Table covers entry ages 18 to 40, ranging from ₹55 to ₹200.
  static double getPmSymMonthlyContribution(num age) {
    final a = age.toInt();
    if (a <= 18) return 55;
    if (a == 19) return 58;
    if (a == 20) return 61;
    if (a == 21) return 64;
    if (a == 22) return 67;
    if (a == 23) return 72;
    if (a == 24) return 76;
    if (a == 25) return 80;
    if (a == 26) return 85;
    if (a == 27) return 90;
    if (a == 28) return 95;
    if (a == 29) return 100;
    if (a == 30) return 105;
    if (a == 31) return 110;
    if (a == 32) return 120;
    if (a == 33) return 130;
    if (a == 34) return 140;
    if (a == 35) return 150;
    if (a == 36) return 160;
    if (a == 37) return 170;
    if (a == 38) return 180;
    if (a == 39) return 190;
    return 200; // age >= 40 (statutory max)
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 5. Atal Pension Yojana (APS/APY) (FIN-06)
  // ──────────────────────────────────────────────────────────────────────────
  /// Returns exact statutory monthly contribution from official PFRDA Master Schedule.
  ///
  /// Verified against PFRDA APY Master Table / Jan Suraksha Portal (ages 18–40).
  static double getApyMonthlyContribution({
    required num ageDouble,
    required double pensionAmount,
  }) {
    final age = ageDouble.toInt().clamp(18, 40);

    // Official 23-tier PFRDA monthly contribution matrix
    // Key: age -> [₹1,000, ₹2,000, ₹3,000, ₹4,000, ₹5,000]
    const apyTable = <int, List<double>>{
      18: [42, 84, 126, 168, 210],
      19: [46, 92, 138, 183, 228],
      20: [50, 100, 150, 198, 248],
      21: [54, 108, 162, 215, 269],
      22: [59, 117, 177, 234, 292],
      23: [64, 127, 192, 254, 318],
      24: [70, 139, 208, 277, 346],
      25: [76, 151, 226, 301, 376],
      26: [82, 164, 246, 327, 409],
      27: [90, 178, 268, 356, 446],
      28: [97, 194, 292, 388, 485],
      29: [106, 212, 318, 423, 529],
      30: [116, 231, 347, 462, 577],
      31: [126, 252, 379, 504, 630],
      32: [138, 276, 414, 551, 689],
      33: [151, 302, 453, 602, 752],
      34: [165, 330, 495, 659, 824],
      35: [181, 362, 543, 722, 902],
      36: [198, 396, 594, 792, 990],
      37: [218, 434, 653, 870, 1087],
      38: [240, 478, 718, 957, 1196],
      39: [264, 528, 792, 1056, 1320],
      40: [291, 582, 873, 1164, 1454],
    };

    final rates = apyTable[age] ?? apyTable[40]!;
    if (pensionAmount <= 1000) return rates[0];
    if (pensionAmount <= 2000) return rates[1];
    if (pensionAmount <= 3000) return rates[2];
    if (pensionAmount <= 4000) return rates[3];
    return rates[4];
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 6. Kisan Vikas Patra (KVP) (FIN-07)
  // ──────────────────────────────────────────────────────────────────────────
  /// Returns exact months required for investment to double under KVP Scheme Rules 2019.
  ///
  /// KVP compounds annually: A = P * (1 + r)^t.
  /// For A = 2P => (1 + r)^t = 2 => t = ln(2) / ln(1 + r) years.
  /// Doubling months = t * 12.
  /// At 7.5% annual rate: (ln(2) / ln(1.075)) * 12 ≈ 115.01 months (9 yr 7 mo).
  static double calculateKvpMonthsToDouble(double annualRate) {
    if (annualRate <= 0) return 0;
    return (log(2) / log(1 + annualRate / 100)) * 12;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 7. Income Tax New Regime FY 2024-25 (FIN-01)
  // ──────────────────────────────────────────────────────────────────────────
  /// Computes Income Tax under New Tax Regime (Section 115BAC) as amended by Finance (No. 2) Act, 2024:
  /// - Standard Deduction: ₹75,000 for salaried employees.
  /// - Tax Slabs:
  ///     ₹0 - ₹3,00,000       : Nil
  ///     ₹3,00,001 - ₹7,00,000  : 5% (max ₹20,000)
  ///     ₹7,00,001 - ₹10,00,000 : 10% (max ₹30,000)
  ///     ₹10,00,001 - ₹12,00,000: 15% (max ₹30,000)
  ///     ₹12,00,001 - ₹15,00,000: 20% (max ₹60,000)
  ///     Above ₹15,00,000     : 30%
  /// - Section 87A Full Rebate: If taxable income <= ₹7,00,000, tax = 0.
  /// - Marginal Relief: Tax payable on income > ₹7,00,000 cannot exceed (taxable income - ₹7,00,000).
  /// - Health & Education Cess: 4% applied to net tax.
  static double calculateIncomeTaxNewRegime({
    required double grossIncome,
    double standardDeduction = 75000,
  }) {
    final taxable = max(0.0, grossIncome - standardDeduction);
    if (taxable <= 700000) return 0.0; // Section 87A full rebate

    double remaining = taxable;
    double baseTax = 0.0;

    if (remaining > 1500000) {
      baseTax += (remaining - 1500000) * 0.30;
      remaining = 1500000;
    }
    if (remaining > 1200000) {
      baseTax += (remaining - 1200000) * 0.20;
      remaining = 1200000;
    }
    if (remaining > 1000000) {
      baseTax += (remaining - 1000000) * 0.15;
      remaining = 1000000;
    }
    if (remaining > 700000) {
      baseTax += (remaining - 700000) * 0.10;
      remaining = 700000;
    }
    if (remaining > 300000) {
      baseTax += (remaining - 300000) * 0.05;
    }

    // Section 87A Marginal Relief for income slightly exceeding ₹7,00,000
    final excessIncome = taxable - 700000;
    if (baseTax > excessIncome) {
      baseTax = excessIncome;
    }

    // Mandatory 4% Health & Education Cess
    return baseTax * 1.04;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 8. Capital Gains Tax (FIN-09)
  // ──────────────────────────────────────────────────────────────────────────
  /// Computes Capital Gains Tax under Finance (No. 2) Act 2024 with mandatory 4% cess.
  ///
  /// - Equity: LTCG > 12 months (12.5% on gains exceeding ₹1.25L exemption), STCG 20%.
  /// - Real Estate: LTCG > 24 months (12.5% without indexation), STCG 30% (illustrative slab).
  /// - Debt / Gold: Physical gold LTCG > 24 months (12.5% without indexation), STCG 30% (illustrative slab).
  ///   Note: Specified Debt Mutual Funds acquired on/after Apr 1, 2023 are taxed at slab rate regardless of holding period.
  /// - Mandates 4% Health & Education Cess on all tax liabilities.
  static ({
    double gains,
    double taxPayable,
    double netProfit,
    bool isLtcg,
  }) calculateCgt({
    required double purchasePrice,
    required double salePrice,
    required double holdingMonths,
    required String assetType,
  }) {
    final gains = max(0.0, salePrice - purchasePrice);

    bool isLtcg;
    double taxRate;
    double taxableGains = gains;

    if (assetType == 'Equity') {
      isLtcg = holdingMonths > 12;
      if (isLtcg) {
        taxRate = 12.5;
        taxableGains = max(0.0, gains - 125000); // ₹1.25L exemption u/s 112A
      } else {
        taxRate = 20.0;
      }
    } else if (assetType == 'Real Estate') {
      isLtcg = holdingMonths > 24;
      taxRate = isLtcg ? 12.5 : 30.0;
    } else {
      // Gold / Unlisted Debt (physical gold LTCG > 24 months at 12.5% without indexation)
      isLtcg = holdingMonths > 24;
      taxRate = isLtcg ? 12.5 : 30.0;
    }

    final baseTax = taxableGains * (taxRate / 100);
    final taxPayable = baseTax * 1.04; // 4% Health & Education Cess
    final netProfit = gains - taxPayable;

    return (
      gains: gains,
      taxPayable: taxPayable,
      netProfit: netProfit,
      isLtcg: isLtcg,
    );
  }
}
