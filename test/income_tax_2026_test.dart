import 'package:flutter_test/flutter_test.dart';
import 'package:emi_calculator/utils/income_tax_2026.dart';

void main() {
  group('FY 2026-27 Excel Workbook Parity Tests (Income-tax Act, 2025)', () {
    test('Excel default values compute exact Old & New Regime totals', () {
      // Defaults: Below 60, Metro=No, Gross=1,500,000, ProfTax=2,400, s.123=150,000
      final comp = IncomeTax2026Engine.calculate(IncomeTax2026Input.excelDefaults());

      // Old Regime assertions
      expect(comp.oldRegime.standardDeduction, equals(50000));
      expect(comp.oldRegime.netSalary, equals(1447600));
      expect(comp.oldRegime.grossTotalIncome, equals(1447600));
      expect(comp.oldRegime.sec123, equals(150000));
      expect(comp.oldRegime.taxableIncome, equals(1297600));
      expect(comp.oldRegime.slabTax, equals(201780));
      expect(comp.oldRegime.rebate, equals(0));
      expect(comp.oldRegime.cess, equals(8071));
      expect(comp.oldRegime.totalTax, equals(209851));
      expect(comp.oldRegime.monthlyTds, equals(17488));

      // New Regime assertions
      expect(comp.newRegime.standardDeduction, equals(75000));
      expect(comp.newRegime.netSalary, equals(1425000));
      expect(comp.newRegime.grossTotalIncome, equals(1425000));
      expect(comp.newRegime.taxableIncome, equals(1425000));
      expect(comp.newRegime.slabTax, equals(93750));
      expect(comp.newRegime.rebate, equals(0));
      expect(comp.newRegime.cess, equals(3750));
      expect(comp.newRegime.totalTax, equals(97500));
      expect(comp.newRegime.monthlyTds, equals(8125));

      // Savings
      expect(comp.betterRegime, equals(BetterRegime.newRegime));
      expect(comp.savings, equals(112351));
    });

    test('New Regime Section 156(2) rebate wipes tax up to ₹12,00,000 taxable income', () {
      // Gross ₹12,75,000 - ₹75,000 std deduction = ₹12,00,000 taxable -> slab tax ₹60,000 - rebate ₹60,000 = ₹0
      final input = IncomeTax2026Input.zero().copyWith(grossSalary: 1275000);
      final comp = IncomeTax2026Engine.calculate(input);

      expect(comp.newRegime.taxableIncome, equals(1200000));
      expect(comp.newRegime.slabTax, equals(60000));
      expect(comp.newRegime.rebate, equals(60000));
      expect(comp.newRegime.totalTax, equals(0));
    });

    test('New Regime Section 156(2)(b) marginal relief caps tax just above ₹12,00,000', () {
      // Gross ₹12,95,000 - ₹75,000 std deduction = ₹12,20,000 taxable.
      // Slab tax: 20k + 40k + 3k = 63,000. Excess over 12L = 20,000.
      // Tax after relief = 20,000; Cess 4% = 800; Total = 20,800.
      final input = IncomeTax2026Input.zero().copyWith(grossSalary: 1295000);
      final comp = IncomeTax2026Engine.calculate(input);

      expect(comp.newRegime.taxableIncome, equals(1220000));
      expect(comp.newRegime.slabTax, equals(63000));
      expect(comp.newRegime.taxAfterRebate, equals(20000));
      expect(comp.newRegime.marginalReliefRebateSaved, equals(43000));
      expect(comp.newRegime.cess, equals(800));
      expect(comp.newRegime.totalTax, equals(20800));
    });

    test('Block 3 caps & Gift cliff rule (< ₹15,000 vs >= ₹15,000)', () {
      final exemptGiftInput = IncomeTax2026Input.zero().copyWith(
        grossSalary: 1500000,
        gratuity: 2500000, // capped at 20,00,000
        leaveEncashment: 3000000, // capped at 25,00,000
        vrsCompensation: 700000, // capped at 5,00,000
        retrenchmentCompensation: 600000, // capped at 5,00,000
        transportAllowanceSpeciallyAbled: 200000, // non-metro cap 96,000
        giftsAndVouchers: 14999, // strictly < 15,000 -> exempt
        isMetro8Cities: false,
      );
      final exemptBlock3 =
          IncomeTax2026Engine.computeBothRegimeExemptions(exemptGiftInput);
      expect(
        exemptBlock3,
        equals(2000000 + 2500000 + 500000 + 500000 + 96000 + 14999),
      );

      // At exactly ₹15,000 gift -> ₹0 exempt! And Metro transport cap -> ₹1,80,000!
      final taxableGiftInput = exemptGiftInput.copyWith(
        giftsAndVouchers: 15000,
        isMetro8Cities: true,
      );
      final taxableBlock3 =
          IncomeTax2026Engine.computeBothRegimeExemptions(taxableGiftInput);
      expect(
        taxableBlock3,
        equals(2000000 + 2500000 + 500000 + 500000 + 180000 + 0),
      );
    });

    test('Block 4 Old-only allowance caps (Education ₹72K, Hostel ₹2.16L)', () {
      final input = IncomeTax2026Input.zero().copyWith(
        hraExemption: 240000,
        ltaExemption: 50000,
        childrenEducationAllowance: 100000, // capped at 72,000
        hostelAllowance: 300000, // capped at 216,000
      );
      expect(
        IncomeTax2026Engine.computeOldOnlyExemptions(input),
        equals(240000 + 50000 + 72000 + 216000),
      );
    });

    test('Family pension s.93(1)(d) applies lower of 1/3 or 25K New / 15K Old', () {
      final input = IncomeTax2026Input.zero().copyWith(familyPension: 90000);
      final comp = IncomeTax2026Engine.calculate(input);

      expect(comp.oldRegime.familyPensionDeduction, equals(15000));
      expect(comp.oldRegime.netFamilyPension, equals(75000));
      expect(comp.newRegime.familyPensionDeduction, equals(25000));
      expect(comp.newRegime.netFamilyPension, equals(65000));
    });

    test('House property set-off & carry-forward rules differ per regime', () {
      final input = IncomeTax2026Input.zero().copyWith(
        grossSalary: 2000000,
        selfOccupiedLoanInterest: 250000, // capped at 2L in Old, 0 in New
        letOutAnnualRent: 300000,
        letOutMunicipalTax: 20000, // NAV = 280,000 -> 70% = 196,000
        letOutLoanInterest: 296000, // let-out net = -100,000
      );
      final comp = IncomeTax2026Engine.calculate(input);

      expect(comp.letOutIncomeOrLoss, equals(-100000));
      // Old: -100k + (-200k) = -300k -> capped at -200k, carry forward 100k
      expect(comp.oldRegime.housePropertyNet, equals(-200000));
      expect(comp.oldRegime.housePropertyLossCarryForward, equals(100000));
      // New: self-occupied ignored, let-out loss cannot set off -> 0 net, 100k unabsorbed
      expect(comp.newRegime.housePropertyNet, equals(0));
      expect(comp.newRegime.housePropertyLossCarryForward, equals(100000));
    });

    test('Employer NPS u/s 124(1)/(2) & Section 153 interest rules', () {
      final input = IncomeTax2026Input.zero().copyWith(
        ageCategory: AgeCategory.senior,
        grossSalary: 2000000,
        savingsInterest: 15000,
        depositInterest: 45000,
        basicPlusDaForNps: 1000000,
        sec124EmployerNps: 140000,
        employerType: EmployerType.private,
      );
      final comp = IncomeTax2026Engine.calculate(input);

      // Private employer: 10% in Old (100K), 14% in New (140K)
      expect(comp.oldRegime.sec124EmployerNps, equals(100000));
      expect(comp.newRegime.sec124EmployerNps, equals(140000));

      // Senior citizen s.153: min(15k + 45k, 50k) = 50,000 in Old, 0 in New
      expect(comp.oldRegime.sec153Interest, equals(50000));
      expect(comp.newRegime.sec153Interest, equals(0));
    });

    test('Surcharge & marginal relief above ₹50L and ₹5Cr Old vs New cap 25%', () {
      // Just above ₹50L in New Regime (taxable = 5,010,000 => gross = 5,085,000)
      final near50L = IncomeTax2026Input.zero().copyWith(grossSalary: 5085000);
      final comp50L = IncomeTax2026Engine.calculate(near50L);
      expect(comp50L.newRegime.taxableIncome, equals(5010000));
      expect(comp50L.newRegime.surchargeRate, equals(0.10));
      expect(comp50L.newRegime.surchargeMarginalReliefSaved, greaterThan(0));

      // Above ₹5Cr: Old surcharge 37%, New surcharge capped at 25%
      final above5Cr = IncomeTax2026Input.zero().copyWith(grossSalary: 60000000);
      final comp5Cr = IncomeTax2026Engine.calculate(above5Cr);
      expect(comp5Cr.oldRegime.surchargeRate, equals(0.37));
      expect(comp5Cr.newRegime.surchargeRate, equals(0.25));
    });

    test('HRA Rule 279 & Section 134 helpers + JSON round-trip', () {
      final hraMetro = IncomeTax2026Engine.calculateHraExemption(
        basicPlusDaAnnual: 1000000,
        hraReceivedAnnual: 500000,
        rentPaidAnnual: 600000,
        isMetro8Cities: true,
      );
      // Actual 500k, Rent-10% = 500k, 50% Basic = 500k => 500k
      expect(hraMetro.exemptHra, equals(500000));

      final hraNonMetro = IncomeTax2026Engine.calculateHraExemption(
        basicPlusDaAnnual: 1000000,
        hraReceivedAnnual: 500000,
        rentPaidAnnual: 600000,
        isMetro8Cities: false,
      );
      // 40% Basic = 400k => 400k
      expect(hraNonMetro.exemptHra, equals(400000));

      final s134 = IncomeTax2026Engine.calculateSec134RentDeduction(
        rentPaidAnnual: 180000,
        adjustedTotalIncome: 1000000,
      );
      // min(60k, 250k, 80k) = 60,000
      expect(s134.eligibleDeduction, equals(60000));

      final orig = IncomeTax2026Input.excelDefaults().copyWith(
        ageCategory: AgeCategory.senior,
        isMetro8Cities: true,
        employerType: EmployerType.government,
        hraExemption: 250000,
      );
      final restored = IncomeTax2026Input.fromJson(orig.toJson());
      expect(restored.ageCategory, equals(AgeCategory.senior));
      expect(restored.isMetro8Cities, isTrue);
      expect(restored.employerType, equals(EmployerType.government));
      expect(restored.hraExemption, equals(250000));
    });
  });
}
