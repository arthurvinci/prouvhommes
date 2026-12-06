import Prouvhommes.SalaireReference

/-!
# Indemnité de rupture (P6)

`indemnité = ⌊ SR × C(min(j, 7300)) ⌋`, avec

* `C(x) = x / 1095` jusqu'à 5 840 jours (16 ans) : un tiers de mois de salaire
  par année d'ancienneté ;
* `C(x) = 6 − (7300 − x)² / 3 197 400` de 16 à 20 ans : un freinage
  quadratique, qui atteint le plafond de 6 mois à 7 300 jours (20 ans) sans
  cassure (même valeur 16/3 et même pente 1/1095 en 5 840 jours) ;

où `SR` est le salaire de référence (`SalaireReference.lean`), en centimes, et
`j` l'ancienneté **en jours**. Arrondi unique au centime inférieur (M5).

La courbe est **concave et part de zéro** : le coût par jour d'ancienneté,
`C(j)/j`, ne croît jamais. C'est ce qui empêche l'employeur de payer moins en
découpant une carrière ou en remplaçant ses salariés plus souvent
(`NonAbus.lean`).

L'indemnité n'est due qu'en cas de résiliation ordinaire par l'employeur.

Résultats principaux :
* `indemniteRupture_le_plafond` (**T-PLAFOND**) : l'indemnité légale ne dépasse
  jamais 6 mois de `SR` (une convention peut prévoir plus :
  `indemnite_applicable_le_plafond`, dans `Hierarchie.lean`) ;
* `indemniteRupture_manipulation` (**T-MANIP**) : après 5 ans à temps plein,
  baisser le dernier salaire de `Δ` baisse l'indemnité de moins de
  `3Δ/11 + 1` centime ;
* `indemnite_saut_quotidien` : un jour d'ancienneté de plus augmente
  l'indemnité d'au plus `1/1095` du salaire de référence, plus un centime.
-/

namespace Prouvhommes

/-- Plafond, en mois de salaire de référence (P6). -/
def plafondMois : ℚ := 6

/-- Ancienneté de saturation, en jours : 20 ans (P6). -/
def ancienneteSaturation : ℕ := 7300

/-- Début du freinage, en jours : 16 ans (P6). -/
def debutFreinage : ℕ := 5840

/-! ## La courbe -/

/-- La courbe de l'indemnité, en mois de `SR`, pour une ancienneté `x` en jours
comprise entre 0 et 7 300 : une droite de pente 1/1095 jusqu'à 5 840 jours,
puis un arc de parabole jusqu'au plafond. -/
def courbe (x : ℚ) : ℚ :=
  if x ≤ 5840 then x / 1095 else 6 - (7300 - x) ^ 2 / 3197400

@[simp] theorem courbe_zero : courbe 0 = 0 := by norm_num [courbe]

theorem courbe_sature : courbe 7300 = 6 := by norm_num [courbe]

/-- **Sous la tangente.** La courbe ne dépasse jamais la droite `x / 1095` :
`x/1095 − (6 − (7300 − x)²/3197400) = (x − 5840)²/3197400 ≥ 0`. -/
theorem courbe_le_tangente (x : ℚ) : courbe x ≤ x / 1095 := by
  unfold courbe
  split_ifs
  · exact le_rfl
  · nlinarith [sq_nonneg (x - 5840)]

theorem courbe_nonneg {x : ℚ} (h0 : 0 ≤ x) (h1 : x ≤ 7300) : 0 ≤ courbe x := by
  unfold courbe
  split_ifs with h
  · positivity
  · nlinarith

theorem courbe_le_plafond (x : ℚ) : courbe x ≤ 6 := by
  unfold courbe
  split_ifs with h
  · linarith
  · nlinarith [sq_nonneg (7300 - x)]

/-- La courbe croît sur `[0, 7300]`. -/
theorem courbe_mono {a b : ℚ} (hab : a ≤ b) (hb : b ≤ 7300) : courbe a ≤ courbe b := by
  unfold courbe
  split_ifs with ha hb' hb' <;> nlinarith

/-- **Pente bornée.** Sur `[0, 7300]`, la courbe ne monte jamais plus vite que
`1/1095` mois de `SR` par jour. -/
theorem courbe_sub_le {a b : ℚ} (hab : a ≤ b) : courbe b - courbe a ≤ (b - a) / 1095 := by
  have ht := courbe_le_tangente b
  unfold courbe at *
  split_ifs at * with ha hb <;> nlinarith

/-! ## Coefficient -/

/-- L'ancienneté retenue, en jours : l'ancienneté, plafonnée à 7 300 jours. -/
def ancienneteRetenue (j : Jour) : ℚ := (min j ancienneteSaturation : ℕ)

theorem ancienneteRetenue_nonneg (j : Jour) : 0 ≤ ancienneteRetenue j := by
  unfold ancienneteRetenue; positivity

theorem ancienneteRetenue_le (j : Jour) : ancienneteRetenue j ≤ 7300 := by
  unfold ancienneteRetenue ancienneteSaturation
  exact_mod_cast min_le_right j 7300

theorem ancienneteRetenue_mono {a b : Jour} (h : a ≤ b) :
    ancienneteRetenue a ≤ ancienneteRetenue b := by
  unfold ancienneteRetenue
  gcongr

theorem ancienneteRetenue_succ_le (j : Jour) :
    ancienneteRetenue (j + 1) ≤ ancienneteRetenue j + 1 := by
  unfold ancienneteRetenue ancienneteSaturation
  exact_mod_cast (by omega : min (j + 1) 7300 ≤ min j 7300 + 1)

/-- Coefficient de l'indemnité, en mois de `SR`, pour une ancienneté `j` en
jours : `C(min(j, 7300))`. -/
def coefficient (j : Jour) : ℚ := courbe (ancienneteRetenue j)

theorem coefficient_nonneg (j : Jour) : 0 ≤ coefficient j :=
  courbe_nonneg (ancienneteRetenue_nonneg j) (ancienneteRetenue_le j)

theorem coefficient_le_plafond (j : Jour) : coefficient j ≤ plafondMois :=
  courbe_le_plafond _

theorem coefficient_mono : Monotone coefficient := fun _ _ h =>
  courbe_mono (ancienneteRetenue_mono h) (ancienneteRetenue_le _)

@[simp] theorem coefficient_zero : coefficient 0 = 0 := by
  simp [coefficient, ancienneteRetenue]

theorem coefficient_sature {j : Jour} (h : ancienneteSaturation ≤ j) :
    coefficient j = plafondMois := by
  unfold coefficient ancienneteRetenue
  rw [min_eq_right h]
  norm_num [ancienneteSaturation, courbe_sature, plafondMois]

/-- Un jour d'ancienneté de plus augmente le coefficient d'au plus `1/1095`
mois de salaire de référence. -/
theorem coefficient_succ_le (j : Jour) : coefficient (j + 1) ≤ coefficient j + 1 / 1095 := by
  unfold coefficient
  have h1 := courbe_sub_le (ancienneteRetenue_mono (Nat.le_succ j))
  have h2 := ancienneteRetenue_succ_le j
  linarith

/-! ### Valeurs -/

example : coefficient 365 = 1 / 3 := by norm_num [coefficient, ancienneteRetenue, ancienneteSaturation, courbe]
example : coefficient 1825 = 5 / 3 := by norm_num [coefficient, ancienneteRetenue, ancienneteSaturation, courbe]
example : coefficient 3650 = 10 / 3 := by norm_num [coefficient, ancienneteRetenue, ancienneteSaturation, courbe]
example : coefficient 5475 = 5 := by norm_num [coefficient, ancienneteRetenue, ancienneteSaturation, courbe]
example : coefficient 6570 = 35 / 6 := by norm_num [coefficient, ancienneteRetenue, ancienneteSaturation, courbe]
example : coefficient 9125 = 6 := by norm_num [coefficient, ancienneteRetenue, ancienneteSaturation, courbe]

/-! ## Montant -/

/-- Montant exact, avant arrondi, en centimes. -/
def indemniteQ (sr : ℚ) (j : Jour) : ℚ := sr * coefficient j

/-- **Indemnité de rupture** (P6), en centimes, arrondie au centime inférieur. -/
def indemnite (sr : ℚ) (j : Jour) : Centimes := ⌊indemniteQ sr j⌋₊

theorem indemniteQ_nonneg {sr : ℚ} (hsr : 0 ≤ sr) (j : Jour) : 0 ≤ indemniteQ sr j :=
  mul_nonneg hsr (coefficient_nonneg j)

theorem indemniteQ_le_plafond {sr : ℚ} (hsr : 0 ≤ sr) (j : Jour) :
    indemniteQ sr j ≤ plafondMois * sr := by
  unfold indemniteQ
  rw [mul_comm plafondMois]
  exact mul_le_mul_of_nonneg_left (coefficient_le_plafond j) hsr

/-- Plafond, avant le filtre sur la cause de rupture. -/
theorem indemnite_le_plafond {sr : ℚ} (hsr : 0 ≤ sr) (j : Jour) :
    (indemnite sr j : ℚ) ≤ plafondMois * sr :=
  (Nat.floor_le (indemniteQ_nonneg hsr j)).trans (indemniteQ_le_plafond hsr j)

/-- L'indemnité croît avec l'ancienneté. -/
theorem indemnite_mono_anciennete {sr : ℚ} (hsr : 0 ≤ sr) : Monotone (indemnite sr) := by
  intro a b h
  exact Nat.floor_mono (mul_le_mul_of_nonneg_left (coefficient_mono h) hsr)

/-- L'indemnité croît avec le salaire de référence. -/
theorem indemnite_mono_sr (j : Jour) : Monotone (fun sr => indemnite sr j) := by
  intro a b h
  exact Nat.floor_mono (mul_le_mul_of_nonneg_right h (coefficient_nonneg j))

@[simp] theorem indemnite_zero (sr : ℚ) : indemnite sr 0 = 0 := by
  simp [indemnite, indemniteQ]

theorem indemnite_sature (sr : ℚ) {j : Jour} (h : ancienneteSaturation ≤ j) :
    indemnite sr j = ⌊plafondMois * sr⌋₊ := by
  rw [indemnite, indemniteQ, coefficient_sature h, mul_comm]

/-- L'arrondi ne coûte jamais plus d'un centime d'écart :
`⌊a⌋ < ⌊b⌋ + (a − b) + 1` dès que `0 ≤ a`. -/
theorem floor_lt_floor_add {a : ℚ} (ha : 0 ≤ a) (b : ℚ) :
    (⌊a⌋₊ : ℚ) < ⌊b⌋₊ + (a - b) + 1 := by
  have h1 := Nat.floor_le ha
  have h2 := Nat.lt_floor_add_one b
  have : b < (⌊b⌋₊ : ℚ) + 1 := by exact_mod_cast h2
  linarith

/-- Une hausse de `d ≥ 0` du salaire de référence augmente l'indemnité de moins
de `6 d + 1` centime. -/
theorem indemnite_lipschitz {sr d : ℚ} (hsr : 0 ≤ sr) (hd : 0 ≤ d) (j : Jour) :
    (indemnite (sr + d) j : ℚ) < indemnite sr j + plafondMois * d + 1 := by
  have h := floor_lt_floor_add (indemniteQ_nonneg (by linarith : 0 ≤ sr + d) j)
    (indemniteQ sr j)
  have hc : indemniteQ (sr + d) j - indemniteQ sr j ≤ plafondMois * d := by
    unfold indemniteQ
    have := mul_le_mul_of_nonneg_left (coefficient_le_plafond j) hd
    nlinarith
  unfold indemnite
  linarith

/-- **Pas d'effet de seuil.** Un jour d'ancienneté de plus augmente l'indemnité
d'au plus `1/1095` du salaire de référence (moins de 0,1 %), plus un centime
d'arrondi. Il n'y a donc aucun jour où retarder ou avancer un licenciement
change beaucoup l'indemnité. Le préavis obéit à la même règle
(`preavis_succ_le`). -/
theorem indemnite_saut_quotidien {sr : ℚ} (hsr : 0 ≤ sr) (j : Jour) :
    (indemnite sr (j + 1) : ℚ) < indemnite sr j + sr / 1095 + 1 := by
  have h := floor_lt_floor_add (indemniteQ_nonneg hsr (j + 1)) (indemniteQ sr j)
  have hc : indemniteQ sr (j + 1) - indemniteQ sr j ≤ sr / 1095 := by
    unfold indemniteQ
    have := mul_le_mul_of_nonneg_left (coefficient_succ_le j) hsr
    nlinarith
  unfold indemnite
  linarith

/-! ## Cas où l'indemnité est due -/

/-- L'indemnité est due en cas de rupture voulue par l'employeur, pendant
l'essai ou par résiliation ordinaire, et d'accord écrit des parties (P6). Sans
cela, la rupture d'essai ou l'accord écrit serait pour l'employeur la voie la
moins chère pour mettre fin au contrat (M9). -/
def indemniteDue : CauseFin → Bool
  | .ruptureEssai .employeur => true
  | .resiliationOrdinaire .employeur => true
  | .accordCommun => true
  | _ => false

theorem indemniteDue_iff (c : CauseFin) :
    indemniteDue c = true ↔
      c = .ruptureEssai .employeur ∨ c = .resiliationOrdinaire .employeur ∨ c = .accordCommun := by
  cases c with
  | ruptureEssai p => cases p <;> simp [indemniteDue]
  | resiliationOrdinaire p => cases p <;> simp [indemniteDue]
  | resiliationImmediate p => simp [indemniteDue]
  | accordCommun => simp [indemniteDue]
  | deces => simp [indemniteDue]

/-- **Indemnité de rupture effectivement versée**, en centimes, à partir de
l'historique des mois (salaire et activité), de l'ancienneté en jours et de la
cause de la fin du contrat. -/
def indemniteRupture (h : List MoisTravaille) (j : Jour) (c : CauseFin) : Centimes :=
  if indemniteDue c then indemnite (salaireReference h) j else 0

/-- Pas d'indemnité en cas de démission, de rupture d'essai par le salarié, de
résiliation immédiate pour juste motif ou de décès. -/
theorem indemniteRupture_eq_zero {c : CauseFin} (hc : c ≠ .resiliationOrdinaire .employeur)
    (hc' : c ≠ .accordCommun) (hc'' : c ≠ .ruptureEssai .employeur)
    (h : List MoisTravaille) (j : Jour) :
    indemniteRupture h j c = 0 := by
  have : indemniteDue c = false := by
    cases hd : indemniteDue c
    · rfl
    · exact absurd ((indemniteDue_iff c).1 hd) (by tauto)
  simp [indemniteRupture, this]

/-- **Plancher de l'accord écrit.** Un accord écrit verse la même indemnité
qu'un licenciement prenant fin le même jour : il ne permet pas à l'employeur
d'éviter l'indemnité (M9). Un accord ou le contrat peut prévoir plus
(`indemnite_ge_legal`). -/
theorem indemniteRupture_accord (h : List MoisTravaille) (j : Jour) :
    indemniteRupture h j .accordCommun = indemniteRupture h j (.resiliationOrdinaire .employeur) := by
  simp [indemniteRupture, indemniteDue]

/-- **Rupture d'essai par l'employeur.** Elle verse la même indemnité qu'un
licenciement à la même ancienneté : l'essai ne permet pas à l'employeur de
faire tourner les salariés sans rien payer (M9). -/
theorem indemniteRupture_essai (h : List MoisTravaille) (j : Jour) :
    indemniteRupture h j (.ruptureEssai .employeur)
      = indemniteRupture h j (.resiliationOrdinaire .employeur) := by
  simp [indemniteRupture, indemniteDue]

/-- **T-PLAFOND.** L'indemnité légale de rupture ne dépasse jamais 6 mois de
salaire de référence, quelle que soit la cause de la fin. Un accord ou le
contrat peut prévoir plus (disposition `relative`), jamais au-delà de ce qu'il
stipule : `indemnite_applicable_le_plafond`. -/
theorem indemniteRupture_le_plafond (h : List MoisTravaille) (j : Jour) (c : CauseFin) :
    (indemniteRupture h j c : ℚ) ≤ 6 * salaireReference h := by
  unfold indemniteRupture
  split
  · exact indemnite_le_plafond (salaireReference_nonneg h) j
  · simpa using salaireReference_nonneg h

/-- **T-MANIP.** Pour un salarié à temps plein depuis au moins 5 ans, si
l'employeur abaisse le dernier salaire de `x + Δ` à `x`, l'indemnité baisse
(au sens large), mais de moins de `3Δ/11 + 1` centime. Exemple : une baisse
de 1 000 € du dernier salaire coûte moins de 272,73 € d'indemnité. -/
theorem indemniteRupture_manipulation (p r : List MoisTravaille)
    (hr : ∀ y ∈ r, y.activite = 1) (hlen : 59 ≤ r.length)
    (x Δ : ℕ) (j : Jour) (c : CauseFin) :
    indemniteRupture (p ++ r ++ [.plein x]) j c ≤ indemniteRupture (p ++ r ++ [.plein (x + Δ)]) j c ∧
      (indemniteRupture (p ++ r ++ [.plein (x + Δ)]) j c : ℚ)
        < indemniteRupture (p ++ r ++ [.plein x]) j c + 3 * Δ / 11 + 1 := by
  have hB : 11 / 12 ≤ masseActivite (p ++ r ++ [.plein x]) := by
    rw [List.append_assoc]
    refine masseActivite_ge_onze_douziemes p _ (fun y hy => ?_) (by simp; omega)
    rcases List.mem_append.1 hy with hy | hy
    · exact hr y hy
    · simp at hy; subst hy; rfl
  have hs := salaireReference_sensibilite (p ++ r) (.plein x) Δ
  have heq : ({ MoisTravaille.plein x with salaire := (MoisTravaille.plein x).salaire + Δ }
      : MoisTravaille) = .plein (x + Δ) := rfl
  rw [heq] at hs
  set d := alphaSR * Δ / masseActivite (p ++ r ++ [.plein x]) with hd
  have hd0 : 0 ≤ d := by
    rw [hd]; have := alphaSR_pos; positivity
  have hdle : d ≤ Δ / 22 := by
    rw [hd, div_le_iff₀ (by linarith)]
    have hΔ : (0 : ℚ) ≤ Δ := by positivity
    have := mul_le_mul_of_nonneg_left hB hΔ
    simp only [alphaSR]
    linarith
  have hsr : salaireReference (p ++ r ++ [.plein (x + Δ)])
      = salaireReference (p ++ r ++ [.plein x]) + d := by linarith
  unfold indemniteRupture
  split
  · rw [hsr]
    refine ⟨indemnite_mono_sr j (by linarith), ?_⟩
    have := indemnite_lipschitz (salaireReference_nonneg (p ++ r ++ [.plein x])) hd0 j
    unfold plafondMois at this
    linarith
  · simp only [Nat.cast_zero, le_refl, true_and]
    positivity

end Prouvhommes
