import { describe, expect, test } from "vitest";
import { q, eq, sub, add, mul, div, cmp, ZERO, toFixed, floor, natFloor } from "./rational.js";
import {
  LAW_PARAMS,
  coefficient,
  currentLawCoefficient,
  curveShape,
  SUSPENDED,
  activityMass,
  referenceSalary,
  severancePay,
} from "./p6.js";

const fired = { kind: "ordinaryTermination", party: "employer" };
const repeat = (n, cents) => Array.from({ length: n }, () => BigInt(cents));

describe("rational", () => {
  test("normalises sign and gcd", () => {
    expect(q(6, -4)).toEqual({ n: -3n, d: 2n });
  });
  test("floor rounds towards −∞", () => {
    expect(floor(q(-7, 2))).toBe(-4n);
    expect(floor(q(7, 2))).toBe(3n);
    expect(natFloor(q(-1, 3))).toBe(0n);
  });
  test("toFixed", () => {
    expect(toFixed(q(87, 2000), 2)).toBe("0.04");
    expect(toFixed(q(81, 16), 2)).toBe("5.06");
    expect(toFixed(q(-1, 8), 2)).toBe("-0.13");
  });
});

// Same values as the `example`s in lean/Prouvhommes/Indemnite.lean.
describe("P6 matches the Lean examples", () => {
  test.each([
    [365, q(1, 3)],
    [1825, q(5, 3)],
    [3650, q(10, 3)],
    [5475, q(5)],
    [6570, q(35, 6)],
    [9125, q(6)],
  ])("coefficient %i", (j, expected) => {
    expect(eq(coefficient(j), expected)).toBe(true);
  });

  test("3,000 € for 15 years, dismissed: 15,000 €", () => {
    expect(severancePay(repeat(180, 300000), 5475, fired)).toBe(1500000n);
  });

  test("line and parabola meet at 5,840 days with the same value and slope", () => {
    expect(eq(coefficient(5840), q(16, 3))).toBe(true);
    const { a, slope } = curveShape();
    expect(eq(a, q(5840))).toBe(true);
    expect(eq(slope, q(1, 1095))).toBe(true);
    // The parabola's first step after the junction is just under the line's.
    expect(cmp(sub(coefficient(5841), coefficient(5840)), q(1, 1095)) < 0).toBe(true);
  });
});

describe("non-abuse (NonAbus.lean)", () => {
  // NonRotation: the cost per day, C(j)/j, never grows. Checked day by day.
  test("coefficient_nonRotation: j·C(j+1) ≤ (j+1)·C(j)", () => {
    for (let j = 1; j <= 7400; j++) {
      expect(cmp(mul(q(j), coefficient(j + 1)), mul(q(j + 1), coefficient(j))) <= 0, `day ${j}`).toBe(true);
    }
  });

  test("coefficient_ge_loi: never below current law up to 7,482 days, then below", () => {
    for (let j = 0; j <= 7482; j++) {
      expect(cmp(currentLawCoefficient(j), coefficient(j)) <= 0, `day ${j}`).toBe(true);
    }
    expect(cmp(currentLawCoefficient(7483), coefficient(7483)) > 0).toBe(true);
  });

  test("droitActuel_abusable: two 10-year contracts cost less than 20 years", () => {
    expect(eq(add(currentLawCoefficient(3650), currentLawCoefficient(3650)), q(5))).toBe(true);
    expect(eq(currentLawCoefficient(7300), q(35, 6))).toBe(true);
  });
});

describe("P6 properties", () => {
  // salaireReference_encadrement: constant full-time salary.
  test("a constant salary is its own reference salary", () => {
    expect(eq(referenceSalary(repeat(37, 250000)), q(250000))).toBe(true);
  });

  // salaireReference_suspendu: a suspended month changes nothing.
  test("a suspended month leaves SR unchanged", () => {
    const h = [...repeat(10, 100000), ...repeat(5, 200000)];
    expect(eq(referenceSalary([...h, SUSPENDED]), referenceSalary(h))).toBe(true);
  });

  // salaireReference_prorata: a partial month paid pro rata changes nothing.
  test("a partial month paid pro rata leaves SR unchanged", () => {
    const h = repeat(24, 300000);
    const activity = q(1, 3);
    const sr = referenceSalary([...h, SUSPENDED]);
    const partial = { salary: 100000n, activity };
    expect(eq(mul(activity, sr), q(100000))).toBe(true);
    expect(eq(referenceSalary([...h, partial]), sr)).toBe(true);
  });

  // salaireReference_mois_proche: no jump between 0 € and 1 cent.
  test("an almost suspended month almost does not count", () => {
    const h = repeat(120, 300000);
    // One cent for a thousandth of a month: SR moves by 13 cents, within the
    // proved bound α(s + τ·SR)/B (125 € with the former rule, which counted
    // the month in full).
    const before = [...h, SUSPENDED];
    const month = { salary: 1n, activity: q(1, 1000) };
    const sr = referenceSalary(before);
    const shift = sub(sr, referenceSalary([...h, month]));
    const bound = div(mul(LAW_PARAMS.alpha, add(q(month.salary), mul(month.activity, sr))), activityMass(before));
    expect(cmp(shift, ZERO) > 0 && cmp(shift, bound) <= 0).toBe(true);
    expect(cmp(shift, q(20)) < 0).toBe(true);
  });

  test("a written agreement pays what a dismissal would (indemniteRupture_accord)", () => {
    const h = repeat(120, 300000);
    expect(severancePay(h, 3650, { kind: "mutualAgreement" })).toBe(severancePay(h, 3650, fired));
    expect(severancePay(h, 3650, { kind: "mutualAgreement" })).toBeGreaterThan(0n);
  });

  test("an employer's trial termination pays what a dismissal would (indemniteRupture_essai)", () => {
    const h = repeat(3, 300000);
    const trial = { kind: "trialTermination", party: "employer" };
    expect(severancePay(h, 90, trial)).toBe(severancePay(h, 90, fired));
    expect(severancePay(h, 90, trial)).toBeGreaterThan(0n);
  });

  test("no severance unless the employer terminates or by agreement", () => {
    const h = repeat(120, 300000);
    for (const cause of [
      { kind: "ordinaryTermination", party: "employee" },
      { kind: "trialTermination", party: "employee" },
      { kind: "immediateTermination", party: "employer" },
      { kind: "death" },
    ]) {
      expect(severancePay(h, 120, cause)).toBe(0n);
    }
  });

  // salaireReference_sensibilite and indemniteRupture_manipulation, on samples.
  // Exact rationals over 60 to 160 months are slow (denominators grow like
  // 24^n): 50 samples, and a budget well above the default 5 s, so a slow CI
  // runner does not fail the test. Lean proves the property for all cases.
  test("last salary moves SR by exactly αΔ/B; after 5 years, severance by < 3Δ/11 + 1", { timeout: 20000 }, () => {
    let seed = 7;
    const rand = (n) => (seed = (seed * 48271) % 2147483647) % n;
    for (let i = 0; i < 50; i++) {
      const old = Array.from({ length: rand(60) }, () =>
        rand(4) ? BigInt(100000 + rand(900000)) : { salary: BigInt(rand(100000)), activity: q(rand(4), 3) },
      );
      const recent = repeat(59 + rand(40), 100000 + rand(900000));
      const x = BigInt(rand(800000));
      const delta = BigInt(rand(500000));
      const m = rand(400 * 30);
      const low = [...old, ...recent, x];
      const high = [...old, ...recent, x + delta];
      const shift = sub(referenceSalary(high), referenceSalary(low));
      expect(eq(shift, div(mul(LAW_PARAMS.alpha, q(delta)), activityMass(low)))).toBe(true);
      const pLow = severancePay(low, m, fired);
      const pHigh = severancePay(high, m, fired);
      expect(pLow <= pHigh).toBe(true);
      // pHigh < pLow + 3Δ/11 + 1  ⇔  11·pHigh < 11·pLow + 3Δ + 11
      expect(11n * pHigh < 11n * pLow + 3n * delta + 11n).toBe(true);
    }
  });

  test("current law, for comparison (charter §5)", () => {
    expect(toFixed(currentLawCoefficient(243), 2)).toBe("0.00");
    expect(toFixed(currentLawCoefficient(365), 2)).toBe("0.25");
    expect(toFixed(currentLawCoefficient(3650), 2)).toBe("2.50");
    expect(toFixed(currentLawCoefficient(7300), 2)).toBe("5.83");
  });

  test("law parameters are frozen", () => {
    expect(Object.isFrozen(LAW_PARAMS)).toBe(true);
    expect(eq(add(LAW_PARAMS.alpha, q(23, 24)), q(1))).toBe(true);
  });
});
