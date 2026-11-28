// Severance pay (P6), mirroring lean/Prouvhommes/{SalaireReference,Indemnite,
// NonAbus}.lean definition by definition. Lean names are given in comments.
// Seniority is in days, as in Lean.
// Amounts are BigInt cents; every intermediate value is an exact rational, with
// a single final floor (charter rule M5).
//
// The thresholds are parameters so the site can show "what if" variants. The
// Lean theorems are proved for LAW_PARAMS only.

import { q, ONE, ZERO, add, sub, mul, div, pow, cmp, natFloor } from "./rational.js";
import { completedMonths } from "./notice.js";

export const LAW_PARAMS = Object.freeze({
  capMonths: q(6), // plafondMois
  saturationDays: 7300, // ancienneteSaturation
  brakingShare: q(4, 5), // debutFreinage = 4/5 of ancienneteSaturation
  alpha: q(1, 24), // alphaSR
});

/** pasEMA: e ↦ α·x + (1 − α)·e */
const emaStep = (alpha, e, x) => add(mul(alpha, x), mul(sub(ONE, alpha), e));

/** sommeExp: exponential sum starting from 0. */
export const expSum = (alpha, values) => values.reduce((e, x) => emaStep(alpha, e, x), ZERO);

/**
 * MoisTravaille: a month of the history, { salary: BigInt cents, activity:
 * rational in [0, 1] }. A bare BigInt is a full month (activity 1) paid that
 * amount (MoisTravaille.plein).
 */
export const fullMonth = (salary) => ({ salary: BigInt(salary), activity: ONE });
/** MoisTravaille.suspendu: no activity, no salary. */
export const SUSPENDED = Object.freeze({ salary: 0n, activity: ZERO });
const asMonth = (m) => (typeof m === "bigint" ? fullMonth(m) : m);

/** masseSalaires */
export const salaryMass = (history, params = LAW_PARAMS) =>
  expSum(params.alpha, history.map((m) => q(asMonth(m).salary)));

/** masseActivite */
export const activityMass = (history, params = LAW_PARAMS) =>
  expSum(params.alpha, history.map((m) => asMonth(m).activity));

/** salaireReference: salary mass / activity mass (0 without any activity). */
export function referenceSalary(history, params = LAW_PARAMS) {
  const b = activityMass(history, params);
  return b.n === 0n ? ZERO : div(salaryMass(history, params), b);
}

/**
 * The curve's shape for given thresholds: a straight line of slope `slope`
 * (months of SR per day) up to `brakingDays`, then a parabola reaching the cap
 * at `saturationDays` with the same slope at the junction and zero slope at
 * the end. With the law's values: slope 1/1095, braking at 5,840 days,
 * parabola 6 − (7300 − x)²/3,197,400.
 */
export function curveShape(params = LAW_PARAMS) {
  const S = q(params.saturationDays);
  const a = mul(params.brakingShare, S);
  const slope = div(mul(q(2), params.capMonths), add(S, a));
  // 6 − (S − x)² / parabola, with parabola = 2(S − a)/slope = (S² − a²)/cap.
  const parabola = div(sub(pow(S, 2), pow(a, 2)), params.capMonths);
  return { S, a, slope, parabola };
}

/** courbe: the line, then the parabola, for 0 ≤ x ≤ saturation (days). */
export function curve(x, params = LAW_PARAMS) {
  const { S, a, slope, parabola } = curveShape(params);
  return cmp(x, a) <= 0 ? mul(slope, x) : sub(params.capMonths, div(pow(sub(S, x), 2), parabola));
}

/** coefficient: courbe(min(j, saturation)), in months of reference salary. */
export const coefficient = (days, params = LAW_PARAMS) =>
  curve(q(Math.min(days, params.saturationDays)), params);

/** indemniteQ: exact amount before rounding, in cents. */
export const severanceExact = (sr, days, params = LAW_PARAMS) =>
  mul(sr, coefficient(days, params));

/** indemnite: rounded down to the cent. */
export const severance = (sr, days, params = LAW_PARAMS) =>
  natFloor(severanceExact(sr, days, params));

/** Number of months of salary history at seniority `days` (moisRevolus). */
export const historyMonths = (days) => completedMonths(days);

/** First day at which `months` months are completed: moisRevolus of it is `months`. */
export const firstDayOfMonths = (months) => Math.ceil((365 * months) / 12);

/**
 * CauseFin. `kind` is "trialTermination" (ruptureEssai), "ordinaryTermination"
 * (resiliationOrdinaire), "immediateTermination" (resiliationImmediate, for
 * just cause), "mutualAgreement" (accordCommun) or "death" (deces); `party`
 * is "employer" or "employee" for the first three.
 */
/** dureeEssaiMax: the longest trial period, in days; a trial ends by then. */
export const TRIAL_MAX_DAYS = 90;

export const isSeveranceDue = (cause) =>
  ((cause.kind === "trialTermination" || cause.kind === "ordinaryTermination") && cause.party === "employer") ||
  cause.kind === "mutualAgreement";

/** indemniteRupture: severance actually paid, in cents, for a seniority in days. */
export const severancePay = (history, days, cause, params = LAW_PARAMS) =>
  isSeveranceDue(cause) ? severance(referenceSalary(history, params), days, params) : 0n;

/** coefficientDroitActuel: current French law (art. L1234-9 and R1234-2 of the
 * Code du travail), for comparison. Nothing before 8 months, then 1/4 month
 * per year up to 10 years and 1/3 beyond, a year counting 365 days. In months
 * of salary, for a seniority in days. */
export function currentLawCoefficient(days) {
  if (completedMonths(days) < 8) return ZERO;
  if (days <= 3650) return q(days, 1460);
  return add(q(5, 2), q(days - 3650, 1095));
}
