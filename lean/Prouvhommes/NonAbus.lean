import Prouvhommes.Indemnite
import Prouvhommes.Preavis
import Prouvhommes.Smoothstep

/-!
# Le principe de non-abus

**Principe.** Aucune stratégie légale de l'employeur ne lui permet d'obtenir le
même travail pour moins cher que la voie normale : un contrat continu, terminé
par un licenciement ordinaire.

Une stratégie est une suite d'épisodes d'emploi, avec un ou plusieurs
salariés ; son coût de rupture est la somme des indemnités versées. Sur la
courbe d'indemnité `I` (en mois de salaire de référence, en fonction de
l'ancienneté en jours), le principe se dit en deux propriétés :

* **non-fractionnement** (`NonFractionnable`) : découper la carrière d'un même
  salarié en plusieurs contrats ne coûte jamais moins que la garder entière ;
* **non-rotation** (`NonRotation`) : remplacer les salariés plus souvent ne
  fait jamais baisser le coût de rupture par jour travaillé, c'est-à-dire que
  `I(j) / j` ne croît pas.

Résultats :
* `nonRotation_nonFractionnable` : la non-rotation entraîne le
  non-fractionnement, pour toute courbe nulle en 0 ;
* `coefficient_nonRotation`, `coefficient_nonFractionnable` : la courbe du
  code (`Indemnite.lean`) vérifie les deux ;
* `nonRotation_plancher` : avec un plafond de 6 mois atteint à 20 ans, la
  non-rotation impose au moins `6j/7300`, soit 0,3 mois par an ;
* `depart_plat_abusable` : une courbe qui part à plat est abusable ; c'est le
  cas de la smoothstep (v0.9) et de la rampe, toutes deux écartées ;
* `coefficient_ge_loi` : jusqu'à 7 482 jours (20,5 ans), la courbe du code
  donne au moins le droit actuel, chaque jour ;
* `droitActuel_abusable` : le droit actuel, lui, est abusable : deux contrats
  de 10 ans coûtent 5 mois de salaire, contre 35/6 pour 20 ans d'affilée.

Le principe vaut pour toute interprétation des notions ouvertes : il ne dépend
que de la forme de la courbe.
-/

namespace Prouvhommes

/-! ## Définitions -/

/-- Un épisode d'emploi : sa durée en jours, et s'il se termine par une
rupture voulue par l'employeur (la seule qui ouvre droit à l'indemnité). -/
structure Episode where
  duree : Jour
  finParEmployeur : Bool

/-- Coût de rupture d'une stratégie : la somme des indemnités versées, en mois
de salaire de référence. -/
def coutRupture (I : Jour → ℚ) (c : List Episode) : ℚ :=
  ((c.filter (·.finParEmployeur)).map (fun e => I e.duree)).sum

/-- **Non-fractionnement.** Découper une carrière en contrats successifs, tous
rompus par l'employeur, ne coûte jamais moins que la carrière entière. -/
def NonFractionnable (I : Jour → ℚ) : Prop :=
  ∀ c : List Episode, (∀ e ∈ c, e.finParEmployeur = true) →
    I (c.map (·.duree)).sum ≤ coutRupture I c

/-- **Non-rotation.** Le coût par jour travaillé, `I j / j`, ne croît pas avec
`j` : garder un salarié plus longtemps ne coûte jamais plus cher par jour. -/
def NonRotation (I : Jour → ℚ) : Prop :=
  ∀ j k : Jour, 0 < j → j ≤ k → (j : ℚ) * I k ≤ k * I j

/-! ## La non-rotation entraîne le non-fractionnement -/

/-- Si `I(j)/j` ne croît pas, `I(a) ≥ a/(a+b) · I(a+b)` et
`I(b) ≥ b/(a+b) · I(a+b)` ; en additionnant, `I(a) + I(b) ≥ I(a+b)`. -/
theorem NonRotation.sousAdditive {I : Jour → ℚ} (hI : NonRotation I) (h0 : I 0 = 0)
    (a b : Jour) : I (a + b) ≤ I a + I b := by
  rcases Nat.eq_zero_or_pos a with rfl | ha
  · simp [h0]
  rcases Nat.eq_zero_or_pos b with rfl | hb
  · simp [h0]
  have h1 := hI a (a + b) ha (Nat.le_add_right a b)
  have h2 := hI b (a + b) hb (Nat.le_add_left b a)
  have hpos : (0 : ℚ) < a + b := by positivity
  push_cast at h1 h2
  have : ((a : ℚ) + b) * I (a + b) ≤ ((a : ℚ) + b) * (I a + I b) := by linarith
  exact le_of_mul_le_mul_left this hpos

/-- **La non-rotation entraîne le non-fractionnement**, pour toute courbe nulle
en 0. -/
theorem nonRotation_nonFractionnable {I : Jour → ℚ} (h0 : I 0 = 0) (hI : NonRotation I) :
    NonFractionnable I := by
  intro c hc
  induction c with
  | nil => simp [coutRupture, h0]
  | cons e c ih =>
    have he : e.finParEmployeur = true := hc e List.mem_cons_self
    have ih := ih (fun e' h' => hc e' (List.mem_cons_of_mem _ h'))
    have hs := hI.sousAdditive h0 e.duree (c.map (·.duree)).sum
    simp only [coutRupture, List.map_cons, List.sum_cons, List.filter_cons, he,
      ↓reduceIte] at ih ⊢
    linarith

/-- **Salaires différents.** Si les contrats successifs ont des salaires de
référence différents `srᵢ`, la non-rotation donne encore
`Σ srᵢ · I(jᵢ) ≥ I(J) · (Σ srᵢ · jᵢ) / J`, où `J = Σ jᵢ`.

Le non-fractionnement en découle si le salaire de référence de la carrière
entière est la moyenne des `srᵢ` pondérée par la durée. Ce n'est **pas** le
cas du salaire de référence du code (`SalaireReference.lean`), qui pondère
davantage les mois récents : avec un salaire qui monte, une carrière découpée
peut coûter un peu moins cher qu'une carrière entière. C'est une limite
assumée (charte, P6 et M9) : le non-fractionnement n'est garanti que pour un
salaire constant d'un contrat à l'autre (`coefficient_nonFractionnable`). -/
theorem nonFractionnable_salaires {I : Jour → ℚ} (h0 : I 0 = 0) (hI : NonRotation I)
    (l : List (ℚ × Jour)) (hl : ∀ p ∈ l, 0 ≤ p.1) :
    I (l.map (·.2)).sum * (l.map (fun p => p.1 * (p.2 : ℚ))).sum
      ≤ (((l.map (·.2)).sum : ℕ) : ℚ) * (l.map (fun p => p.1 * I p.2)).sum := by
  -- On fixe `J` et on raisonne par récurrence sur les contrats, chacun plus
  -- court que `J`.
  suffices H : ∀ (J : Jour) (l : List (ℚ × Jour)), (∀ p ∈ l, 0 ≤ p.1 ∧ p.2 ≤ J) →
      I J * (l.map (fun p => p.1 * (p.2 : ℚ))).sum
        ≤ (J : ℚ) * (l.map (fun p => p.1 * I p.2)).sum by
    refine H _ l (fun p hp => ⟨hl p hp, ?_⟩)
    exact List.le_sum_of_mem (List.mem_map_of_mem hp)
  intro J l hl
  induction l with
  | nil => simp
  | cons p l ih =>
    have ih := ih (fun q hq => hl q (List.mem_cons_of_mem _ hq))
    obtain ⟨hsr, hj⟩ := hl p List.mem_cons_self
    have hterme : (p.2 : ℚ) * I J ≤ J * I p.2 := by
      rcases Nat.eq_zero_or_pos p.2 with h | h
      · simp [h, h0]
      · exact hI _ _ h hj
    simp only [List.map_cons, List.sum_cons]
    nlinarith [mul_le_mul_of_nonneg_left hterme hsr]

/-- **Plancher.** Avec un plafond de 6 mois atteint à 20 ans (7 300 jours), la
non-rotation impose `I(j) ≥ 6j/7300`, soit 0,3 mois par année. Les courbes
admissibles forment donc une famille au-dessus de cette droite. -/
theorem nonRotation_plancher {I : Jour → ℚ} (hI : NonRotation I) (h : I 7300 = 6)
    {j : Jour} (hj0 : 0 < j) (hj : j ≤ 7300) : 6 * j / 7300 ≤ I j := by
  have := hI j 7300 hj0 hj
  rw [h] at this
  push_cast at this
  rw [div_le_iff₀ (by norm_num)]
  linarith

/-! ## La courbe du code -/

/-- Pour `x > 0`, `courbe(x) / x` ne croît pas. -/
theorem courbe_rotation {a b : ℚ} (ha : 0 < a) (hab : a ≤ b) :
    a * courbe b ≤ b * courbe a := by
  unfold courbe
  by_cases hb' : b ≤ 5840
  · have ha' : a ≤ 5840 := hab.trans hb'
    simp only [hb', ha', ↓reduceIte]
    exact le_of_eq (by ring)
  simp only [hb', ↓reduceIte]
  by_cases ha' : a ≤ 5840
  · -- La parabole est sous sa tangente en 5 840, qui passe par l'origine.
    simp only [ha', ↓reduceIte]
    have : 6 - (7300 - b) ^ 2 / 3197400 ≤ b / 1095 := by nlinarith [sq_nonneg (b - 5840)]
    nlinarith
  · -- `b·C(a) − a·C(b) = (b − a)(6 − (7300² − ab)/3197400)`, et `ab ≥ 5840²`.
    simp only [ha', ↓reduceIte]
    have hab2 : 5840 * 5840 ≤ a * b := by nlinarith
    have hfact : b * (6 - (7300 - a) ^ 2 / 3197400) - a * (6 - (7300 - b) ^ 2 / 3197400)
        = (b - a) * (6 - (7300 ^ 2 - a * b) / 3197400) := by ring
    have : 0 ≤ (b - a) * (6 - (7300 ^ 2 - a * b) / 3197400) :=
      mul_nonneg (by linarith) (by nlinarith)
    linarith

/-- **La courbe du code vérifie la non-rotation.** Garder un salarié plus
longtemps ne coûte jamais plus cher par jour travaillé. -/
theorem coefficient_nonRotation : NonRotation coefficient := by
  intro j k hj hjk
  unfold coefficient ancienneteRetenue ancienneteSaturation
  have hk0 : (0 : ℚ) ≤ k := by positivity
  by_cases hjS : j ≤ 7300
  · rw [min_eq_left hjS]
    have hj' : (0 : ℚ) < j := by exact_mod_cast hj
    have hy : ((min k 7300 : ℕ) : ℚ) ≤ k := by exact_mod_cast min_le_left k 7300
    have hjy : (j : ℚ) ≤ (min k 7300 : ℕ) := by exact_mod_cast le_min hjk hjS
    have hjS' : (j : ℚ) ≤ 7300 := by exact_mod_cast hjS
    have h1 := courbe_rotation hj' hjy
    have h2 := courbe_nonneg hj'.le hjS'
    nlinarith
  · have hkS : 7300 ≤ k := by omega
    rw [min_eq_right (show 7300 ≤ j by omega), min_eq_right hkS]
    have : (j : ℚ) ≤ k := by exact_mod_cast hjk
    norm_num [courbe_sature]
    linarith

/-- **La courbe du code vérifie le non-fractionnement.** Licencier puis
réembaucher le même salarié ne coûte jamais moins que le garder. -/
theorem coefficient_nonFractionnable : NonFractionnable coefficient :=
  nonRotation_nonFractionnable coefficient_zero coefficient_nonRotation

/-! ## Les courbes qui partent à plat sont abusables -/

/-- La courbe de la charte v0.9 (écartée), en jours : `6 × S(min(j, 7300)/7300)`,
où `S` est la smoothstep. Sa pente est nulle au départ. -/
def coefficientSmoothstep (j : Jour) : ℚ := 6 * smoothstep ((min j 7300 : ℕ) / 7300)

/-- La rampe (écartée), en mois : un départ quadratique sur un an, une droite de
pente 1/35, puis un freinage quadratique sur les 4 dernières années. Sa pente
est nulle au départ. -/
def rampe (m : Mois) : ℚ :=
  let x : ℚ := (min m 240 : ℕ)
  if x ≤ 12 then x ^ 2 / 840
  else if x ≤ 192 then (x - 6) / 35
  else 6 - (240 - x) ^ 2 / 3360

/-- **Une courbe qui part à plat est abusable.** Si la pente est nulle au
départ, `I(j)/j` tend vers 0 pour les séjours courts alors qu'il est positif
pour les longs. Le contre-exemple tient dès une ancienneté de 1 contre 2 (en
jours pour la smoothstep, en mois pour la rampe). -/
theorem depart_plat_abusable : ¬ NonRotation coefficientSmoothstep ∧ ¬ NonRotation rampe := by
  constructor
  · intro h
    have := h 1 2 (by norm_num) (by norm_num)
    norm_num [coefficientSmoothstep, smoothstep] at this
  · intro h
    have := h 1 2 (by norm_num) (by norm_num)
    norm_num [rampe] at this

/-! ## Comparaison avec le droit actuel -/

/-- L'indemnité légale de licenciement du droit actuel (art. L1234-9 et
R1234-2 du code du travail), en mois de salaire, pour une ancienneté en
jours : rien avant 8 mois, puis 1/4 de mois par année jusqu'à 10 ans et 1/3
au-delà (une année comptant 365 jours). -/
def coefficientDroitActuel (j : Jour) : ℚ :=
  if moisRevolus j < 8 then 0
  else if j ≤ 3650 then (j : ℚ) / 1460
  else 5 / 2 + ((j : ℚ) - 3650) / 1095

/-- **Jamais moins que le droit actuel.** Jusqu'à 7 482 jours d'ancienneté
(20,5 ans), la courbe du code donne au moins l'indemnité légale actuelle,
chaque jour, de l'embauche à la fin. Au-delà, le droit actuel continue de
croître sans plafond. -/
theorem coefficient_ge_loi {j : Jour} (hj : j ≤ 7482) :
    coefficientDroitActuel j ≤ coefficient j := by
  have hj0 : (0 : ℚ) ≤ j := by positivity
  -- Le droit actuel est toujours sous `j/1095` (avant 10 ans, `j/1460` ;
  -- après, `j/1095 − 5/6`), et sous `j/1095 − 5/6` après 10 ans.
  have hloi : coefficientDroitActuel j ≤ (j : ℚ) / 1095 := by
    unfold coefficientDroitActuel
    split_ifs <;> linarith
  have hloi' : 3650 < j → coefficientDroitActuel j ≤ 5 / 2 + ((j : ℚ) - 3650) / 1095 := by
    intro h
    unfold coefficientDroitActuel
    have h' : ¬ j ≤ 3650 := by omega
    have : (3650 : ℚ) < j := by exact_mod_cast h
    split_ifs <;> linarith
  unfold coefficient ancienneteRetenue ancienneteSaturation
  by_cases hS : j ≤ 7300
  · rw [min_eq_left hS]
    unfold courbe
    split_ifs with h
    · exact hloi
    · have h1 : (5840 : ℚ) < j := by linarith
      have hjS : (j : ℚ) ≤ 7300 := by exact_mod_cast hS
      have := hloi' (by exact_mod_cast (show (3650 : ℚ) < j by linarith))
      nlinarith [mul_nonneg (sub_nonneg.2 h1.le) (sub_nonneg.2 hjS)]
  · rw [min_eq_right (by omega)]
    have := hloi' (by omega)
    have : (j : ℚ) ≤ 7482 := by exact_mod_cast hj
    norm_num [courbe_sature]
    linarith

/-- **Le droit actuel est abusable.** Sa courbe s'accélère après 10 ans : deux
contrats de 10 ans coûtent 5 mois de salaire à l'employeur, contre 35/6 pour
20 ans d'affilée. -/
theorem droitActuel_abusable : ¬ NonFractionnable coefficientDroitActuel := by
  intro h
  have := h [⟨3650, true⟩, ⟨3650, true⟩] (by simp)
  norm_num [coefficientDroitActuel, coutRupture, moisRevolus] at this

end Prouvhommes
