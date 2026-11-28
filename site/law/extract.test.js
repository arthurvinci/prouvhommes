// Runs against the real texte/ and lean/ folders: if the law's structure
// changes in a way the site can't read, this fails before the build does.
import { describe, expect, test } from "vitest";
import { fileURLToPath } from "node:url";
import { proofStatus, readLaw } from "./extract.js";
import { ENRICHED } from "./enriched.js";
import { sourceHash } from "./render.js";

const repoRoot = fileURLToPath(new URL("../..", import.meta.url));
const { articles, decls, showcase, motifs } = readLaw(repoRoot);

describe("law extraction", () => {
  test("articles are numbered in document order", () => {
    expect(articles.length).toBeGreaterThan(0);
    articles.forEach((a, i) => expect(a.number).toBe(i + 1));
  });

  test("the severance article is found with its references", () => {
    const art = articles.find((a) => a.label === "art:indemnite");
    expect(art).toBeDefined();
    expect(art.level).toBe("relative");
    expect(art.lean).toContain("indemniteRupture");
    expect(art.theorems).toContain("indemniteRupture_le_plafond");
  });

  test("every Lean name cited by the text exists in Lean", () => {
    const missing = articles
      .flatMap((a) => [...a.lean, ...a.theorems])
      .filter((name) => proofStatus(name, decls, showcase) === "missing");
    expect(missing).toEqual([]);
  });

  // The level printed in the text (M4) must be the one Lean computes with.
  test("articles have the level of the Lean dispositions they cite", () => {
    const mismatches = articles.flatMap((a) =>
      a.lean
        .map((name) => [name, decls.get(name)?.source.match(/niveau := \.(\w+)/)?.[1]])
        .filter(([, level]) => level && level !== a.level)
        .map(([name, level]) => `${a.label ?? a.title}: ${a.level ?? "no level"} ≠ ${name} (${level})`),
    );
    expect(mismatches).toEqual([]);
  });

  test("declarations keep their source and docstring", () => {
    const d = decls.get("coefficient");
    expect(d.kind).toBe("def");
    expect(d.source).toMatch(/^def coefficient .*courbe \(ancienneteRetenue j\)/s);
    expect(d.doc).toMatch(/Coefficient/);
  });

  test("structure fields and inductive constructors are indexed by dotted name", () => {
    const field = decls.get("Contrat.dureeEssai");
    expect(field.kind).toBe("field");
    expect(field.source).toMatch(/^ {2}dureeEssai : ℕ/);
    expect(field.doc).toMatch(/période d'essai/);
    expect(field.parent).toMatchObject({ name: "Contrat", kind: "structure" });

    const ctor = decls.get("CauseFin.deces");
    expect(ctor.kind).toBe("constructor");
    expect(ctor.source.trim()).toBe("| deces");
    expect(ctor.doc).toMatch(/Décès/);
    expect(ctor.parent.header).toBe("inductive CauseFin");

    // `deriving` clauses are not constructors.
    expect(decls.has("CauseFin.deriving")).toBe(false);
  });

  // Fails when the other side edits an annotated article: update the copy in
  // enriched.js, then its sourceHash.
  test("annotated copies match the current LaTeX", () => {
    for (const [label, entry] of Object.entries(ENRICHED)) {
      const article = articles.find((a) => a.label === label);
      expect(article, label).toBeDefined();
      expect(sourceHash(article.body), label).toBe(entry.sourceHash);
    }
  });

  // texte/motifs.tex: one explanation per article, keyed by its label.
  test("every article has exactly one motif, and every motif an article", () => {
    expect(articles.filter((a) => !a.label).map((a) => a.title)).toEqual([]);
    expect(articles.filter((a) => !motifs.has(a.label)).map((a) => a.label)).toEqual([]);
    const labels = new Set(articles.map((a) => a.label));
    expect([...motifs.keys()].filter((l) => !labels.has(l))).toEqual([]);
  });

  test("motifs keep to their convention: plain text, \\ref and \\% only", () => {
    for (const { label, body, ahead } of motifs.values()) {
      const commands = `${body} ${ahead ?? ""}`.match(/\\[a-zA-Z]+/g) ?? [];
      expect(commands.filter((c) => c !== "\\ref"), label).toEqual([]);
    }
    expect(motifs.get("art:repos-hebdomadaire").ahead).toMatch(/D5/);
    expect(motifs.get("art:indemnite").ahead).toBeNull();
    expect(motifs.get("art:heures-sup").body).toContain("10 \\%");
  });

  test("showcase theorems are proved and carry a summary", () => {
    const plafond = showcase.find((e) => e.name === "indemniteRupture_le_plafond");
    expect(plafond.summary).toMatch(/T-PLAFOND/);
    expect(proofStatus("indemniteRupture_le_plafond", decls, showcase)).toBe("proved");
  });
});
