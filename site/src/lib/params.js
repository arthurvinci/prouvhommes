// The live thresholds. Each is edited as an integer on a slider and maps to
// one field of the P6 parameters. Values are mirrored in the URL query
// (?plafond=7) so a variant can be shared as a link.

import { q, eq, mul, div } from "./rational.js";
import { LAW_PARAMS, curveShape } from "./p6.js";
import { cardinal, ordinal, ordinalPlural } from "./french.js";
import { decimal } from "./format.js";

export const PARAM_SPECS = {
  capMonths: {
    query: "plafond",
    label: "Plafond de l’indemnité",
    min: 1, max: 12, step: 1,
    law: 6,
    toParam: (n) => q(n),
    display: (n) => String(n),
    describe: (n) => `${n} mois de salaire de référence`,
  },
  // Edited in years; the law and Lean count it in days (365 a year). The
  // braking starts at 4/5 of it (16 years out of 20).
  saturationYears: {
    query: "saturation",
    label: "Ancienneté à laquelle le plafond est atteint",
    min: 2, max: 40, step: 1,
    law: 20,
    field: "saturationDays",
    toParam: (n) => n * 365,
    display: (n) => decimal(q(n * 365)),
    describe: (n) => `${n} ans, soit ${decimal(q(n * 365))} jours`,
  },
  alpha: {
    query: "poids",
    label: "Poids de chaque nouveau mois",
    min: 2, max: 60, step: 1,
    law: 24,
    toParam: (n) => q(1, n),
    display: (n) => ordinal(n),
    describe: (n) => `1/${n} du salaire du mois`,
  },
};

/** Shape of the severance curve for the slider values. */
const shapeOf = (values) =>
  curveShape({ ...LAW_PARAMS, capMonths: q(values.capMonths), saturationDays: values.saturationYears * 365 });

/** A number as the text writes it: in words when it is a small integer. */
const words = (r) => (r.d === 1n && r.n <= 99n ? cardinal(Number(r.n)) : decimal(r));

/** Words and numbers that follow from a parameter ("vingt-trois vingt-quatrièmes"). */
export const DERIVED = {
  alphaComplement: (values) => `${cardinal(values.alpha - 1)} ${ordinalPlural(values.alpha)}`,
  // The severance curve (art. « Indemnité de rupture »).
  brakingDays: (values) => decimal(shapeOf(values).a),
  slopeDenominator: (values) => decimal(div(q(1), shapeOf(values).slope)),
  parabolaDenominator: (values) => decimal(shapeOf(values).parabola),
  capWords: (values) => cardinal(values.capMonths),
  saturationWords: (values) => cardinal(values.saturationYears),
  brakingYears: (values) => words(div(shapeOf(values).a, q(365))),
  perYear: (values) => {
    const r = mul(shapeOf(values).slope, q(365));
    return eq(r, q(1, 3)) ? "d’un tiers de mois" : `de ${decimal(r, 3)} mois`;
  },
};

const lawValues = () => Object.fromEntries(Object.entries(PARAM_SPECS).map(([k, s]) => [k, s.law]));

class ParamStore extends EventTarget {
  constructor() {
    super();
    this.values = lawValues();
    const query = new URLSearchParams(location.search);
    for (const [name, spec] of Object.entries(PARAM_SPECS)) {
      const raw = Number(query.get(spec.query));
      if (Number.isInteger(raw) && raw >= spec.min && raw <= spec.max && (raw - spec.min) % spec.step === 0) {
        this.values[name] = raw;
      }
    }
  }

  set(name, value) {
    if (this.values[name] === value) return;
    this.values[name] = value;
    this.#changed();
  }

  reset() {
    this.values = lawValues();
    this.#changed();
  }

  /** Parameters in the shape p6.js expects. */
  get p6() {
    return Object.freeze({
      ...LAW_PARAMS,
      ...Object.fromEntries(Object.entries(PARAM_SPECS).map(([k, s]) => [s.field ?? k, s.toParam(this.values[k])])),
    });
  }

  get isLaw() {
    return Object.entries(PARAM_SPECS).every(([k, s]) => this.values[k] === s.law);
  }

  /** Names of the parameters that differ from the law. */
  get changed() {
    return Object.keys(PARAM_SPECS).filter((k) => this.values[k] !== PARAM_SPECS[k].law);
  }

  #changed() {
    const url = new URL(location.href);
    for (const [name, spec] of Object.entries(PARAM_SPECS)) {
      if (this.values[name] === spec.law) url.searchParams.delete(spec.query);
      else url.searchParams.set(spec.query, String(this.values[name]));
    }
    history.replaceState(null, "", url);
    this.dispatchEvent(new Event("change"));
  }
}

export const params = new ParamStore();

/** True when a p6 parameter object equals the law's. */
export const isLawParams = (p) =>
  eq(p.capMonths, LAW_PARAMS.capMonths) &&
  p.saturationDays === LAW_PARAMS.saturationDays &&
  eq(p.brakingShare, LAW_PARAMS.brakingShare) &&
  eq(p.alpha, LAW_PARAMS.alpha);
