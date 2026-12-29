import 'dart:math';

/// Age categories under the Income-tax Act, 2025 & Finance Act 2026.
enum AgeCategory {
  below60('Below 60', 250000),
  senior('Senior (60-79)', 300000),
  superSenior('Super Senior (80+)', 500000);

  final String label;
  final double oldBasicExemption;
  const AgeCategory(this.label, this.oldBasicExemption);
}

/// Employer type determines Old Regime employer NPS cap (14% Govt vs 10% Private).
enum EmployerType {
  private('Private'),
  government('Government');

  final String label;
  const EmployerType(this.label);
}

/// The 8 metro cities eligible for 50% HRA (Rule 279) and ₹15,000/mo transport
/// allowance for specially-abled employees (Rule 280) under Income-tax Rules 2026.
const List<String> kMetro8Cities = [
  'Mumbai',
  'Kolkata',
  'Delhi',
  'Chennai',
  'Hyderabad',
  'Pune',
  'Ahmedabad',
  'Bengaluru',
];

/// Complete inputs matching Blocks 1–7 of the FY 2026-27 (Tax Year 2026-27)
/// Income Tax Calculator workbook under the Income-tax Act, 2025.
class IncomeTax2026Input {
  // Block 1: Filing details
  final AgeCategory ageCategory;
  final bool isMetro8Cities;

  // Block 2: Income
  final double grossSalary;
  final double familyPension;
  final double savingsInterest;
  final double depositInterest;
  final double dividendIncome;
  final double otherSlabIncome;

  // Block 3: Salary deductions & exemptions — available in BOTH regimes
  final double gratuity;
  final double leaveEncashment;
  final double commutedPension;
  final double vrsCompensation;
  final double retrenchmentCompensation;
  final double officialDutyAllowances;
  final double transportAllowanceSpeciallyAbled;
  final double freeMealsVouchers;
  final double giftsAndVouchers;
  final double otherBothRegimeExempt;

  // Block 4: Allowance exemptions — OLD regime only
  final double hraExemption;
  final double ltaExemption;
  final double childrenEducationAllowance;
  final double hostelAllowance;
  final double otherOldOnlyAllowances;

  // Block 5: Salary deductions (s.19)
  final double professionalTax;

  // Block 6: House property
  final double selfOccupiedLoanInterest;
  final double letOutAnnualRent;
  final double letOutMunicipalTax;
  final double letOutLoanInterest;

  // Block 7: Chapter VIII deductions
  final double sec123; // was 80C (cap 1,50,000)
  final double sec124_3; // was 80CCD(1B) (cap 50,000)
  final double sec126Self; // was 80D self/spouse/children
  final double sec126Parents; // was 80D parents
  final bool parentsSenior;
  final double sec124EmployerNps; // was 80CCD(2) (both regimes)
  final double basicPlusDaForNps;
  final EmployerType employerType;
  final double sec129EduLoan; // was 80E
  final double sec133Donations; // was 80G
  final double sec134RentPaid; // was 80GG
  final double sec154DisabilityMedical; // was 80U / 80DD / 80DDB
  final double otherChapterVIII;

  const IncomeTax2026Input({
    this.ageCategory = AgeCategory.below60,
    this.isMetro8Cities = false,
    this.grossSalary = 1500000,
    this.familyPension = 0,
    this.savingsInterest = 0,
    this.depositInterest = 0,
    this.dividendIncome = 0,
    this.otherSlabIncome = 0,
    this.gratuity = 0,
    this.leaveEncashment = 0,
    this.commutedPension = 0,
    this.vrsCompensation = 0,
    this.retrenchmentCompensation = 0,
    this.officialDutyAllowances = 0,
    this.transportAllowanceSpeciallyAbled = 0,
    this.freeMealsVouchers = 0,
    this.giftsAndVouchers = 0,
    this.otherBothRegimeExempt = 0,
    this.hraExemption = 0,
    this.ltaExemption = 0,
    this.childrenEducationAllowance = 0,
    this.hostelAllowance = 0,
    this.otherOldOnlyAllowances = 0,
    this.professionalTax = 2400,
    this.selfOccupiedLoanInterest = 0,
    this.letOutAnnualRent = 0,
    this.letOutMunicipalTax = 0,
    this.letOutLoanInterest = 0,
    this.sec123 = 150000,
    this.sec124_3 = 0,
    this.sec126Self = 0,
    this.sec126Parents = 0,
    this.parentsSenior = false,
    this.sec124EmployerNps = 0,
    this.basicPlusDaForNps = 0,
    this.employerType = EmployerType.private,
    this.sec129EduLoan = 0,
    this.sec133Donations = 0,
    this.sec134RentPaid = 0,
    this.sec154DisabilityMedical = 0,
    this.otherChapterVIII = 0,
  });

  /// Preset matching the default Excel sheet values.
  factory IncomeTax2026Input.excelDefaults() => const IncomeTax2026Input();

  /// Blank slate with all numbers at zero.
  factory IncomeTax2026Input.zero() => const IncomeTax2026Input(
        grossSalary: 0,
        professionalTax: 0,
        sec123: 0,
      );

  IncomeTax2026Input copyWith({
    AgeCategory? ageCategory,
    bool? isMetro8Cities,
    double? grossSalary,
    double? familyPension,
    double? savingsInterest,
    double? depositInterest,
    double? dividendIncome,
    double? otherSlabIncome,
    double? gratuity,
    double? leaveEncashment,
    double? commutedPension,
    double? vrsCompensation,
    double? retrenchmentCompensation,
    double? officialDutyAllowances,
    double? transportAllowanceSpeciallyAbled,
    double? freeMealsVouchers,
    double? giftsAndVouchers,
    double? otherBothRegimeExempt,
    double? hraExemption,
    double? ltaExemption,
    double? childrenEducationAllowance,
    double? hostelAllowance,
    double? otherOldOnlyAllowances,
    double? professionalTax,
    double? selfOccupiedLoanInterest,
    double? letOutAnnualRent,
    double? letOutMunicipalTax,
    double? letOutLoanInterest,
    double? sec123,
    double? sec124_3,
    double? sec126Self,
    double? sec126Parents,
    bool? parentsSenior,
    double? sec124EmployerNps,
    double? basicPlusDaForNps,
    EmployerType? employerType,
    double? sec129EduLoan,
    double? sec133Donations,
    double? sec134RentPaid,
    double? sec154DisabilityMedical,
    double? otherChapterVIII,
  }) {
    return IncomeTax2026Input(
      ageCategory: ageCategory ?? this.ageCategory,
      isMetro8Cities: isMetro8Cities ?? this.isMetro8Cities,
      grossSalary: grossSalary ?? this.grossSalary,
      familyPension: familyPension ?? this.familyPension,
      savingsInterest: savingsInterest ?? this.savingsInterest,
      depositInterest: depositInterest ?? this.depositInterest,
      dividendIncome: dividendIncome ?? this.dividendIncome,
      otherSlabIncome: otherSlabIncome ?? this.otherSlabIncome,
      gratuity: gratuity ?? this.gratuity,
      leaveEncashment: leaveEncashment ?? this.leaveEncashment,
      commutedPension: commutedPension ?? this.commutedPension,
      vrsCompensation: vrsCompensation ?? this.vrsCompensation,
      retrenchmentCompensation:
          retrenchmentCompensation ?? this.retrenchmentCompensation,
      officialDutyAllowances:
          officialDutyAllowances ?? this.officialDutyAllowances,
      transportAllowanceSpeciallyAbled: transportAllowanceSpeciallyAbled ??
          this.transportAllowanceSpeciallyAbled,
      freeMealsVouchers: freeMealsVouchers ?? this.freeMealsVouchers,
      giftsAndVouchers: giftsAndVouchers ?? this.giftsAndVouchers,
      otherBothRegimeExempt:
          otherBothRegimeExempt ?? this.otherBothRegimeExempt,
      hraExemption: hraExemption ?? this.hraExemption,
      ltaExemption: ltaExemption ?? this.ltaExemption,
      childrenEducationAllowance:
          childrenEducationAllowance ?? this.childrenEducationAllowance,
      hostelAllowance: hostelAllowance ?? this.hostelAllowance,
      otherOldOnlyAllowances:
          otherOldOnlyAllowances ?? this.otherOldOnlyAllowances,
      professionalTax: professionalTax ?? this.professionalTax,
      selfOccupiedLoanInterest:
          selfOccupiedLoanInterest ?? this.selfOccupiedLoanInterest,
      letOutAnnualRent: letOutAnnualRent ?? this.letOutAnnualRent,
      letOutMunicipalTax: letOutMunicipalTax ?? this.letOutMunicipalTax,
      letOutLoanInterest: letOutLoanInterest ?? this.letOutLoanInterest,
      sec123: sec123 ?? this.sec123,
      sec124_3: sec124_3 ?? this.sec124_3,
      sec126Self: sec126Self ?? this.sec126Self,
      sec126Parents: sec126Parents ?? this.sec126Parents,
      parentsSenior: parentsSenior ?? this.parentsSenior,
      sec124EmployerNps: sec124EmployerNps ?? this.sec124EmployerNps,
      basicPlusDaForNps: basicPlusDaForNps ?? this.basicPlusDaForNps,
      employerType: employerType ?? this.employerType,
      sec129EduLoan: sec129EduLoan ?? this.sec129EduLoan,
      sec133Donations: sec133Donations ?? this.sec133Donations,
      sec134RentPaid: sec134RentPaid ?? this.sec134RentPaid,
      sec154DisabilityMedical:
          sec154DisabilityMedical ?? this.sec154DisabilityMedical,
      otherChapterVIII: otherChapterVIII ?? this.otherChapterVIII,
    );
  }

  Map<String, dynamic> toJson() => {
        'ageCategory': ageCategory.name,
        'isMetro8Cities': isMetro8Cities,
        'grossSalary': grossSalary,
        'familyPension': familyPension,
        'savingsInterest': savingsInterest,
        'depositInterest': depositInterest,
        'dividendIncome': dividendIncome,
        'otherSlabIncome': otherSlabIncome,
        'gratuity': gratuity,
        'leaveEncashment': leaveEncashment,
        'commutedPension': commutedPension,
        'vrsCompensation': vrsCompensation,
        'retrenchmentCompensation': retrenchmentCompensation,
        'officialDutyAllowances': officialDutyAllowances,
        'transportAllowanceSpeciallyAbled': transportAllowanceSpeciallyAbled,
        'freeMealsVouchers': freeMealsVouchers,
        'giftsAndVouchers': giftsAndVouchers,
        'otherBothRegimeExempt': otherBothRegimeExempt,
        'hraExemption': hraExemption,
        'ltaExemption': ltaExemption,
        'childrenEducationAllowance': childrenEducationAllowance,
        'hostelAllowance': hostelAllowance,
        'otherOldOnlyAllowances': otherOldOnlyAllowances,
        'professionalTax': professionalTax,
        'selfOccupiedLoanInterest': selfOccupiedLoanInterest,
        'letOutAnnualRent': letOutAnnualRent,
        'letOutMunicipalTax': letOutMunicipalTax,
        'letOutLoanInterest': letOutLoanInterest,
        'sec123': sec123,
        'sec124_3': sec124_3,
        'sec126Self': sec126Self,
        'sec126Parents': sec126Parents,
        'parentsSenior': parentsSenior,
        'sec124EmployerNps': sec124EmployerNps,
        'basicPlusDaForNps': basicPlusDaForNps,
        'employerType': employerType.name,
        'sec129EduLoan': sec129EduLoan,
        'sec133Donations': sec133Donations,
        'sec134RentPaid': sec134RentPaid,
        'sec154DisabilityMedical': sec154DisabilityMedical,
        'otherChapterVIII': otherChapterVIII,
      };

  factory IncomeTax2026Input.fromJson(Map<String, dynamic> json) {
    double numVal(String k, [double fallback = 0]) =>
        ((json[k] as num?) ?? fallback).toDouble();
    return IncomeTax2026Input(
      ageCategory: AgeCategory.values.firstWhere(
        (e) => e.name == json['ageCategory'],
        orElse: () => AgeCategory.below60,
      ),
      isMetro8Cities: (json['isMetro8Cities'] as bool?) ?? false,
      grossSalary: numVal('grossSalary', 1500000),
      familyPension: numVal('familyPension'),
      savingsInterest: numVal('savingsInterest'),
      depositInterest: numVal('depositInterest'),
      dividendIncome: numVal('dividendIncome'),
      otherSlabIncome: numVal('otherSlabIncome'),
      gratuity: numVal('gratuity'),
      leaveEncashment: numVal('leaveEncashment'),
      commutedPension: numVal('commutedPension'),
      vrsCompensation: numVal('vrsCompensation'),
      retrenchmentCompensation: numVal('retrenchmentCompensation'),
      officialDutyAllowances: numVal('officialDutyAllowances'),
      transportAllowanceSpeciallyAbled:
          numVal('transportAllowanceSpeciallyAbled'),
      freeMealsVouchers: numVal('freeMealsVouchers'),
      giftsAndVouchers: numVal('giftsAndVouchers'),
      otherBothRegimeExempt: numVal('otherBothRegimeExempt'),
      hraExemption: numVal('hraExemption'),
      ltaExemption: numVal('ltaExemption'),
      childrenEducationAllowance: numVal('childrenEducationAllowance'),
      hostelAllowance: numVal('hostelAllowance'),
      otherOldOnlyAllowances: numVal('otherOldOnlyAllowances'),
      professionalTax: numVal('professionalTax', 2400),
      selfOccupiedLoanInterest: numVal('selfOccupiedLoanInterest'),
      letOutAnnualRent: numVal('letOutAnnualRent'),
      letOutMunicipalTax: numVal('letOutMunicipalTax'),
      letOutLoanInterest: numVal('letOutLoanInterest'),
      sec123: numVal('sec123', 150000),
      sec124_3: numVal('sec124_3'),
      sec126Self: numVal('sec126Self'),
      sec126Parents: numVal('sec126Parents'),
      parentsSenior: (json['parentsSenior'] as bool?) ?? false,
      sec124EmployerNps: numVal('sec124EmployerNps'),
      basicPlusDaForNps: numVal('basicPlusDaForNps'),
      employerType: EmployerType.values.firstWhere(
        (e) => e.name == json['employerType'],
        orElse: () => EmployerType.private,
      ),
      sec129EduLoan: numVal('sec129EduLoan'),
      sec133Donations: numVal('sec133Donations'),
      sec134RentPaid: numVal('sec134RentPaid'),
      sec154DisabilityMedical: numVal('sec154DisabilityMedical'),
      otherChapterVIII: numVal('otherChapterVIII'),
    );
  }
}

/// One tax slab entry in the slab-by-slab computation breakdown.
class SlabTaxSlice {
  final String rangeLabel;
  final double ratePercent;
  final double taxableInSlab;
  final double taxAmount;

  const SlabTaxSlice({
    required this.rangeLabel,
    required this.ratePercent,
    required this.taxableInSlab,
    required this.taxAmount,
  });
}

/// Full computation result for a single tax regime (matches Rows 69–97).
class RegimeComputation {
  final bool isNewRegime;
  final double grossSalary;
  final double bothRegimeExemptions;
  final double oldOnlyExemptions;
  final double standardDeduction;
  final double professionalTax;
  final double netSalary;
  final double netFamilyPension;
  final double familyPensionDeduction;
  final double interestDividendOtherIncome;
  final double letOutNetBeforeSetoff;
  final double housePropertyNet;
  final double housePropertyLossCarryForward;
  final double grossTotalIncome;

  // Chapter VIII deductions
  final double sec123;
  final double sec124_3;
  final double sec126;
  final double sec124EmployerNps;
  final double sec153Interest;
  final double otherChapterVIII;

  final double totalChapterVIIIDeductions;
  final double taxableIncome;
  final List<SlabTaxSlice> slabBreakdown;
  final double slabTax;
  final double rebate;
  final double marginalReliefRebateSaved;
  final double taxAfterRebate;
  final double surchargeRate;
  final double surchargeThreshold;
  final double taxAtThreshold;
  final double surchargeRateAtThreshold;
  final double surcharge;
  final double surchargeMarginalReliefSaved;
  final double cess;
  final double totalTax;
  final double effectiveRateOnGtiPercent;
  final double monthlyTds;

  const RegimeComputation({
    required this.isNewRegime,
    required this.grossSalary,
    required this.bothRegimeExemptions,
    required this.oldOnlyExemptions,
    required this.standardDeduction,
    required this.professionalTax,
    required this.netSalary,
    required this.netFamilyPension,
    required this.familyPensionDeduction,
    required this.interestDividendOtherIncome,
    required this.letOutNetBeforeSetoff,
    required this.housePropertyNet,
    required this.housePropertyLossCarryForward,
    required this.grossTotalIncome,
    required this.sec123,
    required this.sec124_3,
    required this.sec126,
    required this.sec124EmployerNps,
    required this.sec153Interest,
    required this.otherChapterVIII,
    required this.totalChapterVIIIDeductions,
    required this.taxableIncome,
    required this.slabBreakdown,
    required this.slabTax,
    required this.rebate,
    required this.marginalReliefRebateSaved,
    required this.taxAfterRebate,
    required this.surchargeRate,
    required this.surchargeThreshold,
    required this.taxAtThreshold,
    required this.surchargeRateAtThreshold,
    required this.surcharge,
    required this.surchargeMarginalReliefSaved,
    required this.cess,
    required this.totalTax,
    required this.effectiveRateOnGtiPercent,
    required this.monthlyTds,
  });
}

enum BetterRegime { newRegime, oldRegime, equal }

/// Side-by-side comparison result of Old vs New Regime for FY 2026-27.
class IncomeTax2026Comparison {
  final RegimeComputation oldRegime;
  final RegimeComputation newRegime;
  final BetterRegime betterRegime;
  final double savings;
  final double letOutIncomeOrLoss;
  final double totalCashInflowBeforeTax;

  const IncomeTax2026Comparison({
    required this.oldRegime,
    required this.newRegime,
    required this.betterRegime,
    required this.savings,
    required this.letOutIncomeOrLoss,
    required this.totalCashInflowBeforeTax,
  });

  double get netTakeHomeNewAnnual =>
      max(0.0, totalCashInflowBeforeTax - newRegime.totalTax);
  double get netTakeHomeOldAnnual =>
      max(0.0, totalCashInflowBeforeTax - oldRegime.totalTax);
}

/// HRA exemption breakdown under Schedule III Sl.11 / Rule 279.
class HraExemptionResult {
  final double actualHra;
  final double rentMinusTenPercentSalary;
  final double metroPercentOfSalary;
  final double metroPercentRate;
  final double exemptHra;
  final double taxableHra;

  const HraExemptionResult({
    required this.actualHra,
    required this.rentMinusTenPercentSalary,
    required this.metroPercentOfSalary,
    required this.metroPercentRate,
    required this.exemptHra,
    required this.taxableHra,
  });
}

/// Section 134 (was 80GG) rent deduction breakdown when no HRA is received.
class Sec134RentResult {
  final double statutoryMax60k;
  final double twentyFivePercentIncome;
  final double rentMinusTenPercentIncome;
  final double eligibleDeduction;

  const Sec134RentResult({
    required this.statutoryMax60k,
    required this.twentyFivePercentIncome,
    required this.rentMinusTenPercentIncome,
    required this.eligibleDeduction,
  });
}

/// Personalized tax-saving tip / compliance alert.
class TaxTip {
  final String title;
  final String description;
  final bool isWarning;
  final double? potentialHeadroom;

  const TaxTip({
    required this.title,
    required this.description,
    this.isWarning = false,
    this.potentialHeadroom,
  });
}

/// Pure statutory calculation engine for FY 2026-27 (Tax Year 2026-27)
/// under the Income-tax Act, 2025, Finance Act 2026, and Income-tax Rules 2026.
class IncomeTax2026Engine {
  IncomeTax2026Engine._();

  /// Block 3 total (caps auto-applied) — Row 29 of Calculator sheet.
  static double computeBothRegimeExemptions(IncomeTax2026Input input) {
    final transportCap = input.isMetro8Cities ? 180000.0 : 96000.0;
    final giftExempt = input.giftsAndVouchers < 15000 ? input.giftsAndVouchers : 0.0;

    return min(max(0.0, input.gratuity), 2000000.0) +
        min(max(0.0, input.leaveEncashment), 2500000.0) +
        max(0.0, input.commutedPension) +
        min(max(0.0, input.vrsCompensation), 500000.0) +
        min(max(0.0, input.retrenchmentCompensation), 500000.0) +
        max(0.0, input.officialDutyAllowances) +
        min(max(0.0, input.transportAllowanceSpeciallyAbled), transportCap) +
        max(0.0, input.freeMealsVouchers) +
        max(0.0, giftExempt) +
        max(0.0, input.otherBothRegimeExempt);
  }

  /// Block 4 total (caps auto-applied) — Row 37 of Calculator sheet.
  static double computeOldOnlyExemptions(IncomeTax2026Input input) {
    return max(0.0, input.hraExemption) +
        max(0.0, input.ltaExemption) +
        min(max(0.0, input.childrenEducationAllowance), 72000.0) +
        min(max(0.0, input.hostelAllowance), 216000.0) +
        max(0.0, input.otherOldOnlyAllowances);
  }

  /// Block 6 Let-out property income/(loss) after 30% standard deduction — Row 48.
  static double computeLetOutIncomeOrLoss(IncomeTax2026Input input) {
    if (input.letOutAnnualRent <= 0) return 0.0;
    return ((input.letOutAnnualRent - input.letOutMunicipalTax) * 0.7 -
            input.letOutLoanInterest)
        .roundToDouble();
  }

  /// Computes complete Old vs New Regime comparison matching the Excel sheet.
  static IncomeTax2026Comparison calculate(IncomeTax2026Input input) {
    final bothExempt = computeBothRegimeExemptions(input);
    final oldOnlyExempt = computeOldOnlyExemptions(input);
    final letOutNet = computeLetOutIncomeOrLoss(input);

    final otherIncome = max(0.0, input.savingsInterest) +
        max(0.0, input.depositInterest) +
        max(0.0, input.dividendIncome) +
        max(0.0, input.otherSlabIncome);

    final oldRegime = _computeOldRegime(
      input: input,
      bothExempt: bothExempt,
      oldOnlyExempt: oldOnlyExempt,
      letOutNet: letOutNet,
      otherIncome: otherIncome,
    );

    final newRegime = _computeNewRegime(
      input: input,
      bothExempt: bothExempt,
      letOutNet: letOutNet,
      otherIncome: otherIncome,
    );

    final BetterRegime better;
    if (newRegime.totalTax < oldRegime.totalTax) {
      better = BetterRegime.newRegime;
    } else if (oldRegime.totalTax < newRegime.totalTax) {
      better = BetterRegime.oldRegime;
    } else {
      better = BetterRegime.equal;
    }

    final savings = (oldRegime.totalTax - newRegime.totalTax).abs();
    final totalCashInflow = max(0.0, input.grossSalary) +
        max(0.0, input.familyPension) +
        otherIncome +
        max(0.0, input.letOutAnnualRent - input.letOutMunicipalTax);

    return IncomeTax2026Comparison(
      oldRegime: oldRegime,
      newRegime: newRegime,
      betterRegime: better,
      savings: savings,
      letOutIncomeOrLoss: letOutNet,
      totalCashInflowBeforeTax: totalCashInflow,
    );
  }

  static RegimeComputation _computeOldRegime({
    required IncomeTax2026Input input,
    required double bothExempt,
    required double oldOnlyExempt,
    required double letOutNet,
    required double otherIncome,
  }) {
    final gross = max(0.0, input.grossSalary);
    final stdDed = min(50000.0, max(0.0, gross - bothExempt - oldOnlyExempt));
    final profTax = max(0.0, input.professionalTax);
    final netSalary =
        max(0.0, gross - bothExempt - oldOnlyExempt - stdDed - profTax);

    final fpGross = max(0.0, input.familyPension);
    final fpDed = min(15000.0, fpGross / 3.0);
    final netFamilyPension = max(0.0, fpGross - fpDed);

    final rawHp = letOutNet - min(max(0.0, input.selfOccupiedLoanInterest), 200000.0);
    final hpNet = max(-200000.0, rawHp);
    final hpCarryForward = rawHp < -200000.0 ? (-rawHp - 200000.0) : 0.0;

    final gti = max(0.0, netSalary + netFamilyPension + otherIncome + hpNet);

    final sec123 = min(max(0.0, input.sec123), 150000.0);
    final sec124_3 = min(max(0.0, input.sec124_3), 50000.0);

    final self80dCap =
        input.ageCategory == AgeCategory.below60 ? 25000.0 : 50000.0;
    final parents80dCap = input.parentsSenior ? 50000.0 : 25000.0;
    final sec126 = min(max(0.0, input.sec126Self), self80dCap) +
        min(max(0.0, input.sec126Parents), parents80dCap);

    final npsRate = input.employerType == EmployerType.government ? 0.14 : 0.10;
    final sec124EmpNps = min(
      max(0.0, input.sec124EmployerNps),
      max(0.0, input.basicPlusDaForNps) * npsRate,
    );

    final sec153 = input.ageCategory == AgeCategory.below60
        ? min(max(0.0, input.savingsInterest), 10000.0)
        : min(
            max(0.0, input.savingsInterest) + max(0.0, input.depositInterest),
            50000.0,
          );

    final otherChVIII = max(0.0, input.sec129EduLoan) +
        max(0.0, input.sec133Donations) +
        max(0.0, input.sec134RentPaid) +
        max(0.0, input.sec154DisabilityMedical) +
        max(0.0, input.otherChapterVIII);

    final totalDeductions =
        sec123 + sec124_3 + sec126 + sec124EmpNps + sec153 + otherChVIII;
    final taxableIncome = max(0.0, (gti - totalDeductions).roundToDouble());

    final slabSlices = _oldSlabSlices(taxableIncome, input.ageCategory);
    final slabTax = _oldSlabTax(taxableIncome, input.ageCategory);

    // Section 156(1) rebate: up to ₹12,500 if total income <= ₹5,00,000
    final rebate = taxableIncome <= 500000.0 ? min(slabTax, 12500.0) : 0.0;
    final taxAfterRebate = max(0.0, slabTax - rebate);

    // Surcharge with marginal relief (Old regime max 37% above 5Cr)
    final double surchargeRate;
    final double threshold;
    final double rateAtThreshold;
    if (taxableIncome > 50000000.0) {
      surchargeRate = 0.37;
      threshold = 50000000.0;
      rateAtThreshold = 0.25;
    } else if (taxableIncome > 20000000.0) {
      surchargeRate = 0.25;
      threshold = 20000000.0;
      rateAtThreshold = 0.15;
    } else if (taxableIncome > 10000000.0) {
      surchargeRate = 0.15;
      threshold = 10000000.0;
      rateAtThreshold = 0.10;
    } else if (taxableIncome > 5000000.0) {
      surchargeRate = 0.10;
      threshold = 5000000.0;
      rateAtThreshold = 0.0;
    } else {
      surchargeRate = 0.0;
      threshold = 0.0;
      rateAtThreshold = 0.0;
    }

    final taxAtThreshold =
        threshold == 0 ? 0.0 : _oldSlabTax(threshold, input.ageCategory);

    double surcharge = 0.0;
    double surchargeReliefSaved = 0.0;
    if (surchargeRate > 0) {
      final unrelieved = taxAfterRebate * surchargeRate;
      final cap = max(
        0.0,
        taxAtThreshold * (1.0 + rateAtThreshold) +
            (taxableIncome - threshold) -
            taxAfterRebate,
      );
      surcharge = min(unrelieved, cap).roundToDouble();
      surchargeReliefSaved = max(0.0, unrelieved.roundToDouble() - surcharge);
    }

    final cess = ((taxAfterRebate + surcharge) * 0.04).roundToDouble();
    final totalTax = taxAfterRebate + surcharge + cess;
    final effRate = gti > 0 ? (totalTax / gti) * 100.0 : 0.0;
    final monthlyTds = (totalTax / 12.0).roundToDouble();

    return RegimeComputation(
      isNewRegime: false,
      grossSalary: gross,
      bothRegimeExemptions: bothExempt,
      oldOnlyExemptions: oldOnlyExempt,
      standardDeduction: stdDed,
      professionalTax: profTax,
      netSalary: netSalary,
      netFamilyPension: netFamilyPension,
      familyPensionDeduction: fpDed,
      interestDividendOtherIncome: otherIncome,
      letOutNetBeforeSetoff: letOutNet,
      housePropertyNet: hpNet,
      housePropertyLossCarryForward: hpCarryForward,
      grossTotalIncome: gti,
      sec123: sec123,
      sec124_3: sec124_3,
      sec126: sec126,
      sec124EmployerNps: sec124EmpNps,
      sec153Interest: sec153,
      otherChapterVIII: otherChVIII,
      totalChapterVIIIDeductions: totalDeductions,
      taxableIncome: taxableIncome,
      slabBreakdown: slabSlices,
      slabTax: slabTax,
      rebate: rebate,
      marginalReliefRebateSaved: 0.0,
      taxAfterRebate: taxAfterRebate,
      surchargeRate: surchargeRate,
      surchargeThreshold: threshold,
      taxAtThreshold: taxAtThreshold,
      surchargeRateAtThreshold: rateAtThreshold,
      surcharge: surcharge,
      surchargeMarginalReliefSaved: surchargeReliefSaved,
      cess: cess,
      totalTax: totalTax,
      effectiveRateOnGtiPercent: effRate,
      monthlyTds: monthlyTds,
    );
  }

  static RegimeComputation _computeNewRegime({
    required IncomeTax2026Input input,
    required double bothExempt,
    required double letOutNet,
    required double otherIncome,
  }) {
    final gross = max(0.0, input.grossSalary);
    final stdDed = min(75000.0, max(0.0, gross - bothExempt));
    final netSalary = max(0.0, gross - bothExempt - stdDed);

    final fpGross = max(0.0, input.familyPension);
    final fpDed = min(25000.0, fpGross / 3.0);
    final netFamilyPension = max(0.0, fpGross - fpDed);

    // Section 202(2): self-occupied interest not allowed; let-out loss cannot set off
    final hpNet = max(0.0, letOutNet);
    final hpCarryForward = letOutNet < 0 ? -letOutNet : 0.0;

    final gti = max(0.0, netSalary + netFamilyPension + otherIncome + hpNet);

    // Employer NPS u/s 124(1)/(2) — 14% for all employers in New regime
    final sec124EmpNps = min(
      max(0.0, input.sec124EmployerNps),
      max(0.0, input.basicPlusDaForNps) * 0.14,
    );

    final taxableIncome = max(0.0, (gti - sec124EmpNps).roundToDouble());

    final slabSlices = _newSlabSlices(taxableIncome);
    final slabTax = _newSlabTax(taxableIncome);

    // Section 156(2): Rebate up to ₹60,000 if <= ₹12,00,000 + marginal relief above ₹12L
    final rebate = taxableIncome <= 1200000.0 ? min(slabTax, 60000.0) : 0.0;
    final double taxAfterRebate;
    final double marginalReliefSaved;
    if (taxableIncome <= 1200000.0) {
      taxAfterRebate = max(0.0, slabTax - rebate);
      marginalReliefSaved = 0.0;
    } else {
      taxAfterRebate = min(slabTax, taxableIncome - 1200000.0);
      marginalReliefSaved = max(0.0, slabTax - taxAfterRebate);
    }

    // Surcharge with marginal relief (New regime capped at 25%)
    final double surchargeRate;
    final double threshold;
    final double rateAtThreshold;
    if (taxableIncome > 20000000.0) {
      surchargeRate = 0.25;
      threshold = 20000000.0;
      rateAtThreshold = 0.15;
    } else if (taxableIncome > 10000000.0) {
      surchargeRate = 0.15;
      threshold = 10000000.0;
      rateAtThreshold = 0.10;
    } else if (taxableIncome > 5000000.0) {
      surchargeRate = 0.10;
      threshold = 5000000.0;
      rateAtThreshold = 0.0;
    } else {
      surchargeRate = 0.0;
      threshold = 0.0;
      rateAtThreshold = 0.0;
    }

    final taxAtThreshold = threshold == 0 ? 0.0 : _newSlabTax(threshold);

    double surcharge = 0.0;
    double surchargeReliefSaved = 0.0;
    if (surchargeRate > 0) {
      final unrelieved = taxAfterRebate * surchargeRate;
      final cap = max(
        0.0,
        taxAtThreshold * (1.0 + rateAtThreshold) +
            (taxableIncome - threshold) -
            taxAfterRebate,
      );
      surcharge = min(unrelieved, cap).roundToDouble();
      surchargeReliefSaved = max(0.0, unrelieved.roundToDouble() - surcharge);
    }

    final cess = ((taxAfterRebate + surcharge) * 0.04).roundToDouble();
    final totalTax = taxAfterRebate + surcharge + cess;
    final effRate = gti > 0 ? (totalTax / gti) * 100.0 : 0.0;
    final monthlyTds = (totalTax / 12.0).roundToDouble();

    return RegimeComputation(
      isNewRegime: true,
      grossSalary: gross,
      bothRegimeExemptions: bothExempt,
      oldOnlyExemptions: 0.0,
      standardDeduction: stdDed,
      professionalTax: 0.0,
      netSalary: netSalary,
      netFamilyPension: netFamilyPension,
      familyPensionDeduction: fpDed,
      interestDividendOtherIncome: otherIncome,
      letOutNetBeforeSetoff: letOutNet,
      housePropertyNet: hpNet,
      housePropertyLossCarryForward: hpCarryForward,
      grossTotalIncome: gti,
      sec123: 0.0,
      sec124_3: 0.0,
      sec126: 0.0,
      sec124EmployerNps: sec124EmpNps,
      sec153Interest: 0.0,
      otherChapterVIII: 0.0,
      totalChapterVIIIDeductions: sec124EmpNps,
      taxableIncome: taxableIncome,
      slabBreakdown: slabSlices,
      slabTax: slabTax,
      rebate: rebate,
      marginalReliefRebateSaved: marginalReliefSaved,
      taxAfterRebate: taxAfterRebate,
      surchargeRate: surchargeRate,
      surchargeThreshold: threshold,
      taxAtThreshold: taxAtThreshold,
      surchargeRateAtThreshold: rateAtThreshold,
      surcharge: surcharge,
      surchargeMarginalReliefSaved: surchargeReliefSaved,
      cess: cess,
      totalTax: totalTax,
      effectiveRateOnGtiPercent: effRate,
      monthlyTds: monthlyTds,
    );
  }

  static double _oldSlabTax(double income, AgeCategory age) {
    if (age == AgeCategory.superSenior) {
      return (max(0.0, min(income, 1000000.0) - 500000.0) * 0.20 +
              max(0.0, income - 1000000.0) * 0.30)
          .roundToDouble();
    }
    final basic = age.oldBasicExemption;
    return (max(0.0, min(income, 500000.0) - basic) * 0.05 +
            max(0.0, min(income, 1000000.0) - 500000.0) * 0.20 +
            max(0.0, income - 1000000.0) * 0.30)
        .roundToDouble();
  }

  static List<SlabTaxSlice> _oldSlabSlices(double income, AgeCategory age) {
    if (age == AgeCategory.superSenior) {
      final s1 = min(income, 500000.0);
      final s2 = max(0.0, min(income, 1000000.0) - 500000.0);
      final s3 = max(0.0, income - 1000000.0);
      return [
        SlabTaxSlice(
            rangeLabel: '₹0 – ₹5L',
            ratePercent: 0,
            taxableInSlab: s1,
            taxAmount: 0),
        SlabTaxSlice(
            rangeLabel: '₹5L – ₹10L',
            ratePercent: 20,
            taxableInSlab: s2,
            taxAmount: s2 * 0.20),
        SlabTaxSlice(
            rangeLabel: 'Above ₹10L',
            ratePercent: 30,
            taxableInSlab: s3,
            taxAmount: s3 * 0.30),
      ];
    }
    final basic = age.oldBasicExemption;
    final basicLabel = age == AgeCategory.senior ? '₹3L' : '₹2.5L';
    final s1 = min(income, basic);
    final s2 = max(0.0, min(income, 500000.0) - basic);
    final s3 = max(0.0, min(income, 1000000.0) - 500000.0);
    final s4 = max(0.0, income - 1000000.0);
    return [
      SlabTaxSlice(
          rangeLabel: '₹0 – $basicLabel',
          ratePercent: 0,
          taxableInSlab: s1,
          taxAmount: 0),
      SlabTaxSlice(
          rangeLabel: '$basicLabel – ₹5L',
          ratePercent: 5,
          taxableInSlab: s2,
          taxAmount: s2 * 0.05),
      SlabTaxSlice(
          rangeLabel: '₹5L – ₹10L',
          ratePercent: 20,
          taxableInSlab: s3,
          taxAmount: s3 * 0.20),
      SlabTaxSlice(
          rangeLabel: 'Above ₹10L',
          ratePercent: 30,
          taxableInSlab: s4,
          taxAmount: s4 * 0.30),
    ];
  }

  static double _newSlabTax(double income) {
    return (max(0.0, min(income, 800000.0) - 400000.0) * 0.05 +
            max(0.0, min(income, 1200000.0) - 800000.0) * 0.10 +
            max(0.0, min(income, 1600000.0) - 1200000.0) * 0.15 +
            max(0.0, min(income, 2000000.0) - 1600000.0) * 0.20 +
            max(0.0, min(income, 2400000.0) - 2000000.0) * 0.25 +
            max(0.0, income - 2400000.0) * 0.30)
        .roundToDouble();
  }

  static List<SlabTaxSlice> _newSlabSlices(double income) {
    final s1 = min(income, 400000.0);
    final s2 = max(0.0, min(income, 800000.0) - 400000.0);
    final s3 = max(0.0, min(income, 1200000.0) - 800000.0);
    final s4 = max(0.0, min(income, 1600000.0) - 1200000.0);
    final s5 = max(0.0, min(income, 2000000.0) - 1600000.0);
    final s6 = max(0.0, min(income, 2400000.0) - 2000000.0);
    final s7 = max(0.0, income - 2400000.0);
    return [
      SlabTaxSlice(
          rangeLabel: '₹0 – ₹4L',
          ratePercent: 0,
          taxableInSlab: s1,
          taxAmount: 0),
      SlabTaxSlice(
          rangeLabel: '₹4L – ₹8L',
          ratePercent: 5,
          taxableInSlab: s2,
          taxAmount: s2 * 0.05),
      SlabTaxSlice(
          rangeLabel: '₹8L – ₹12L',
          ratePercent: 10,
          taxableInSlab: s3,
          taxAmount: s3 * 0.10),
      SlabTaxSlice(
          rangeLabel: '₹12L – ₹16L',
          ratePercent: 15,
          taxableInSlab: s4,
          taxAmount: s4 * 0.15),
      SlabTaxSlice(
          rangeLabel: '₹16L – ₹20L',
          ratePercent: 20,
          taxableInSlab: s5,
          taxAmount: s5 * 0.20),
      SlabTaxSlice(
          rangeLabel: '₹20L – ₹24L',
          ratePercent: 25,
          taxableInSlab: s6,
          taxAmount: s6 * 0.25),
      SlabTaxSlice(
          rangeLabel: 'Above ₹24L',
          ratePercent: 30,
          taxableInSlab: s7,
          taxAmount: s7 * 0.30),
    ];
  }

  /// Calculates exempt HRA under Schedule III Sl.11 & Rule 279 (FY 2026-27).
  static HraExemptionResult calculateHraExemption({
    required double basicPlusDaAnnual,
    required double hraReceivedAnnual,
    required double rentPaidAnnual,
    required bool isMetro8Cities,
  }) {
    final actual = max(0.0, hraReceivedAnnual);
    final rentExcess = max(0.0, rentPaidAnnual - 0.10 * max(0.0, basicPlusDaAnnual));
    final rate = isMetro8Cities ? 0.50 : 0.40;
    final salaryCap = max(0.0, basicPlusDaAnnual) * rate;
    final exempt = min(actual, min(rentExcess, salaryCap)).roundToDouble();
    return HraExemptionResult(
      actualHra: actual,
      rentMinusTenPercentSalary: rentExcess,
      metroPercentOfSalary: salaryCap,
      metroPercentRate: rate * 100,
      exemptHra: exempt,
      taxableHra: max(0.0, actual - exempt),
    );
  }

  /// Calculates Section 134 (was 80GG) rent deduction when no HRA is received.
  static Sec134RentResult calculateSec134RentDeduction({
    required double rentPaidAnnual,
    required double adjustedTotalIncome,
  }) {
    const cap60k = 60000.0;
    final twentyFivePct = max(0.0, adjustedTotalIncome) * 0.25;
    final rentExcess = max(0.0, rentPaidAnnual - 0.10 * max(0.0, adjustedTotalIncome));
    final eligible = min(cap60k, min(twentyFivePct, rentExcess)).roundToDouble();
    return Sec134RentResult(
      statutoryMax60k: cap60k,
      twentyFivePercentIncome: twentyFivePct,
      rentMinusTenPercentIncome: rentExcess,
      eligibleDeduction: eligible,
    );
  }

  /// Estimates how much *additional* Old-Regime-only deduction (e.g. HRA, 80D, home loan)
  /// would be needed for Old Regime tax to match New Regime tax.
  /// Returns null if Old Regime is already <= New Regime, or if New Regime tax is 0
  /// and Old Regime would require reducing taxable income below ₹5L (or impossible).
  static double? calculateExtraOldDeductionsToBreakEven(IncomeTax2026Input input) {
    final base = calculate(input);
    if (base.oldRegime.totalTax <= base.newRegime.totalTax) return 0.0;

    final targetTax = base.newRegime.totalTax;
    // Maximum possible extra deduction cannot exceed old taxable income.
    final maxPossible = base.oldRegime.taxableIncome;
    if (maxPossible <= 0) return null;

    // Test at maxPossible (taxable income -> 0 => tax = 0 <= targetTax)
    double low = 0.0;
    double high = maxPossible;
    for (int i = 0; i < 40; i++) {
      final mid = (low + high) / 2.0;
      final testComp = calculate(
        input.copyWith(otherOldOnlyAllowances: input.otherOldOnlyAllowances + mid),
      );
      if (testComp.oldRegime.totalTax <= targetTax) {
        high = mid;
      } else {
        low = mid;
      }
    }
    return high.ceilToDouble();
  }

  /// Generates personalized optimization tips & statutory alerts from user inputs.
  static List<TaxTip> generateTips(
    IncomeTax2026Input input,
    IncomeTax2026Comparison comp,
  ) {
    final tips = <TaxTip>[];

    // 1. Gift threshold cliff warning (Rule 15 Sl.4)
    if (input.giftsAndVouchers >= 15000) {
      tips.add(TaxTip(
        title: 'Employer Gift Cliff Triggered (Rule 15)',
        description:
            'Total gifts of ₹${input.giftsAndVouchers.round()} reached ₹15,000 or more, making the entire gift value taxable in BOTH regimes (exempt only when strictly below ₹15,000).',
        isWarning: true,
      ));
    }

    // 2. New Regime s.156(2)(b) Marginal Relief active
    if (comp.newRegime.marginalReliefRebateSaved > 0) {
      tips.add(TaxTip(
        title: 'Section 156 Marginal Relief Applied (New Regime)',
        description:
            'Your New Regime taxable income is just above ₹12,00,000, so marginal relief saved ₹${comp.newRegime.marginalReliefRebateSaved.round()} before cess (you pay only the excess over ₹12L plus 4% cess).',
      ));
    }

    // 3. Employer NPS u/s 124(1)/(2) — works in BOTH regimes!
    if (input.basicPlusDaForNps > 0) {
      final maxNewEmpNps = input.basicPlusDaForNps * 0.14;
      final unusedNewEmpNps = max(0.0, maxNewEmpNps - input.sec124EmployerNps);
      if (unusedNewEmpNps >= 1000 && comp.newRegime.totalTax > 0) {
        tips.add(TaxTip(
          title: 'Employer NPS Headroom (Works in New Regime!)',
          description:
              'You can claim up to 14% of Basic+DA (₹${maxNewEmpNps.round()}) u/s 124(1)/(2) even under the New Regime. Unused limit: ₹${unusedNewEmpNps.round()}.',
          potentialHeadroom: unusedNewEmpNps,
        ));
      }
    } else if (input.grossSalary > 1275000 && input.sec124EmployerNps == 0) {
      tips.add(const TaxTip(
        title: 'Save Tax in New Regime via Corporate NPS',
        description:
            'Employer NPS u/s 124(1)/(2) (up to 14% of Basic+DA) is one of the few deductions allowed in the New Regime. Enter Basic+DA & Employer NPS in Block 7 to see savings.',
      ));
    }

    // 4. House property loss carry-forward alert
    if (comp.newRegime.housePropertyLossCarryForward > 0 &&
        comp.betterRegime == BetterRegime.newRegime) {
      tips.add(TaxTip(
        title: 'Unabsorbed House Property Loss in New Regime',
        description:
            '₹${comp.newRegime.housePropertyLossCarryForward.round()} of let-out house property loss cannot be set off against salary in the New Regime u/s 202(2)(b)(ii).',
        isWarning: true,
      ));
    }
    if (comp.oldRegime.housePropertyLossCarryForward > 0) {
      tips.add(TaxTip(
        title: 'House Property Loss Carry-Forward (Old Regime)',
        description:
            'Set-off against salary is capped at ₹2,00,000. Remaining ₹${comp.oldRegime.housePropertyLossCarryForward.round()} can be carried forward for 8 years against house property income.',
      ));
    }

    // 5. Unused Old Regime s.123 / s.124(3) / s.126 headroom when Old is better or close
    final unused123 = max(0.0, 150000.0 - input.sec123);
    final unused124_3 = max(0.0, 50000.0 - input.sec124_3);
    if (unused123 > 0 && comp.oldRegime.totalTax > 0) {
      tips.add(TaxTip(
        title: 'Section 123 (80C) Unused Limit (Old Regime)',
        description:
            '₹${unused123.round()} remaining out of the ₹1,50,000 cap (EPF, PPF, ELSS, LIC, home loan principal).',
        potentialHeadroom: unused123,
      ));
    }
    if (unused124_3 > 0 && comp.oldRegime.totalTax > 0) {
      tips.add(TaxTip(
        title: 'Additional Own NPS u/s 124(3) (Old Regime)',
        description:
            '₹${unused124_3.round()} remaining out of the ₹50,000 exclusive NPS limit (was 80CCD(1B)).',
        potentialHeadroom: unused124_3,
      ));
    }

    // 6. Surcharge marginal relief notice
    if (comp.newRegime.surchargeMarginalReliefSaved > 0 ||
        comp.oldRegime.surchargeMarginalReliefSaved > 0) {
      final saved = max(
        comp.newRegime.surchargeMarginalReliefSaved,
        comp.oldRegime.surchargeMarginalReliefSaved,
      );
      tips.add(TaxTip(
        title: 'Surcharge Marginal Relief Active',
        description:
            'Marginal relief near the surcharge threshold reduced your surcharge by ₹${saved.round()}.',
      ));
    }

    return tips;
  }
}
