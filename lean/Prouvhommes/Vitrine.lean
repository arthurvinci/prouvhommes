import Prouvhommes.Preavis
import Prouvhommes.Indemnite
import Prouvhommes.NonAbus
import Prouvhommes.Rupture
import Prouvhommes.Hierarchie
import Prouvhommes.TempsDeTravail
import Prouvhommes.HeuresSup
import Prouvhommes.Conges
import Prouvhommes.Modele

/-!
# Vitrine

Les théorèmes phares du code. Pour chacun, `#guard_msgs` fige la sortie de
`#print axioms` : la compilation échoue si une preuve dépend de `sorryAx`
ou d'un axiome autre que les trois axiomes standard de Lean
(`propext`, `Classical.choice`, `Quot.sound`). Certaines preuves n'en utilisent
qu'une partie.
-/

namespace Prouvhommes

/-! ## Préavis (P3, P4) -/

/-! Le préavis n'est jamais inférieur à 7 jours. -/

/-- info: 'Prouvhommes.preavis_ge_7' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms preavis_ge_7

/-! Le préavis croît avec l'ancienneté. -/

/-- info: 'Prouvhommes.preavis_monotone' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms preavis_monotone

/-! Pas d'effet de seuil : notifier un jour plus tard fait finir le contrat 1 ou 2 jours plus tard, jamais plus. -/

/-- info: 'Prouvhommes.fin_preavis_succ' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms fin_preavis_succ

/-! ## Indemnité de rupture (P6) -/

/-! T-PLAFOND : l'indemnité légale ne dépasse jamais 6 mois de salaire de référence. -/

/-- info: 'Prouvhommes.indemniteRupture_le_plafond' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemniteRupture_le_plafond

/-! Seul un accord ou le contrat peut dépasser ce plafond, et jamais au-delà de ce qu'il stipule. -/

/-- info: 'Prouvhommes.indemnite_applicable_le_plafond' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemnite_applicable_le_plafond

/-! T-MANIP : après 5 ans à temps plein, baisser le dernier salaire de Δ baisse l'indemnité de moins de 3Δ/11 + 1 centime. -/

/-- info: 'Prouvhommes.indemniteRupture_manipulation' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemniteRupture_manipulation

/-! Le dernier salaire pèse exactement α/B dans le salaire de référence (moins de 1/22 après 5 ans à temps plein). -/

/-- info: 'Prouvhommes.salaireReference_sensibilite' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms salaireReference_sensibilite

/-! Un mois partiel payé au prorata ne change pas le salaire de référence. -/

/-- info: 'Prouvhommes.salaireReference_prorata' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms salaireReference_prorata

/-! Un mois presque suspendu compte presque pas : le salaire de référence est continu en l'activité. -/

/-- info: 'Prouvhommes.salaireReference_mois_proche' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms salaireReference_mois_proche

/-! Pas d'indemnité hors rupture par l'employeur (essai ou licenciement) et accord écrit. -/

/-- info: 'Prouvhommes.indemniteRupture_eq_zero' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemniteRupture_eq_zero

/-! L'indemnité croît avec l'ancienneté. -/

/-- info: 'Prouvhommes.indemnite_mono_anciennete' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemnite_mono_anciennete

/-! Pas d'effet de seuil : un jour d'ancienneté de plus augmente l'indemnité d'au plus 1/1095 du salaire de référence, plus un centime. -/

/-- info: 'Prouvhommes.indemnite_saut_quotidien' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemnite_saut_quotidien

/-! ## Non-abus -/

/-! La courbe d'indemnité vérifie la non-rotation : garder un salarié plus longtemps ne coûte jamais plus cher par jour travaillé. -/

/-- info: 'Prouvhommes.coefficient_nonRotation' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms coefficient_nonRotation

/-! Pour toute courbe nulle en 0, la non-rotation entraîne le non-fractionnement. -/

/-- info: 'Prouvhommes.nonRotation_nonFractionnable' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms nonRotation_nonFractionnable

/-! Licencier puis réembaucher le même salarié ne coûte jamais moins que le garder. -/

/-- info: 'Prouvhommes.coefficient_nonFractionnable' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms coefficient_nonFractionnable

/-! Jusqu'à 20,5 ans d'ancienneté, l'indemnité n'est jamais inférieure à celle du droit actuel. -/

/-- info: 'Prouvhommes.coefficient_ge_loi' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms coefficient_ge_loi

/-! ## Rupture (P1, P3, P4, P8, P9, P9 bis) -/

/-! T-PREAVIS : toute fin est justifiée par un préavis couru, ou par un juste motif, un accord écrit ou un décès survenu le jour même. -/

/-- info: 'Prouvhommes.fin_justifiee' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms fin_justifiee

/-! Un licenciement après l'essai laisse au moins la durée d'essai plus le préavis à la fin de l'essai (38 jours pour l'essai par défaut), quels que soient l'accord d'entreprise et le contrat. -/

/-- info: 'Prouvhommes.duree_minimale' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms duree_minimale

/-! Pas de préavis ordinaire avant la fin de l'essai. -/

/-- info: 'Prouvhommes.preavis_ordinaire_apres_essai' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms preavis_ordinaire_apres_essai

/-! Une résiliation immédiate est déclenchée le jour même, par la partie qui résilie, sur un juste motif, pour toute interprétation. -/

/-- info: 'Prouvhommes.fin_resiliationImmediate' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms fin_resiliationImmediate

/-! Sans notification, juste motif, accord écrit ni décès, la relation ne prend jamais fin. -/

/-- info: 'Prouvhommes.pas_de_terme' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms pas_de_terme

/-! Protection : une notification reçue pendant une protection ne fonde jamais un licenciement. -/

/-- info: 'Prouvhommes.protection_nullite' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms protection_nullite

/-! Protection : le préavis de l'employeur court autant de journées hors protection que sa durée. -/

/-- info: 'Prouvhommes.protection_suspend' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms protection_suspend

/-! ## Modèle composé : conventions, rupture et indemnité ensemble -/

/-! Faire signer un accord écrit au lieu de licencier met fin au contrat plus tôt, mais l'accord verse l'indemnité d'un licenciement prenant fin le même jour. -/

/-- info: 'Prouvhommes.accord_paie_licenciement' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms accord_paie_licenciement

/-! Un accord écrit verse la même indemnité qu'un licenciement prenant fin le même jour. -/

/-- info: 'Prouvhommes.indemniteRupture_accord' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemniteRupture_accord

/-! Une rupture d'essai par l'employeur verse la même indemnité qu'un licenciement. -/

/-- info: 'Prouvhommes.indemniteRupture_essai' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms indemniteRupture_essai

/-! Un licenciement reçu au jour 364 finit au jour 393, reçu au jour 365 il finit au jour 395 (31 jours plus tard avec les anciens paliers). -/

/-- info: 'Prouvhommes.continuite_preavis' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms continuite_preavis

/-! ## Hiérarchie des normes (M4, P15) -/

/-! Absolue : aucune dérogation. -/

/-- info: 'Prouvhommes.applicable_absolue' depends on axioms: [propext] -/
#guard_msgs in #print axioms applicable_absolue

/-! Relative : jamais moins favorable que la loi. -/

/-- info: 'Prouvhommes.applicable_relative_plancher' depends on axioms: [propext] -/
#guard_msgs in #print axioms applicable_relative_plancher

/-! Relative : principe de faveur, au moins aussi favorable que chaque stipulation. -/

/-- info: 'Prouvhommes.applicable_relative_faveur' depends on axioms: [propext, Quot.sound] -/
#guard_msgs in #print axioms applicable_relative_faveur

/-! Relative : une clause moins favorable que la loi est sans effet. -/

/-- info: 'Prouvhommes.applicable_relative_clause_defavorable' depends on axioms: [propext] -/
#guard_msgs in #print axioms applicable_relative_clause_defavorable

/-! Dispositive : primauté de l'accord d'entreprise (P15). -/

/-- info: 'Prouvhommes.applicable_dispositive_accord' depends on axioms: [propext] -/
#guard_msgs in #print axioms applicable_dispositive_accord

/-! Dispositive : la limite absolue n'est jamais dépassée. -/

/-- info: 'Prouvhommes.applicable_dispositive_limite' depends on axioms: [propext] -/
#guard_msgs in #print axioms applicable_dispositive_limite

/-! Le préavis dû par l'employeur n'est jamais plus court que le préavis légal. -/

/-- info: 'Prouvhommes.preavisEmployeur_ge_legal' depends on axioms: [propext] -/
#guard_msgs in #print axioms preavisEmployeur_ge_legal

/-! Le préavis dû par le salarié n'est jamais plus long que le préavis légal. -/

/-- info: 'Prouvhommes.preavisSalarie_le_legal' depends on axioms: [propext] -/
#guard_msgs in #print axioms preavisSalarie_le_legal

/-! L'essai ne dépasse jamais 90 jours. -/

/-- info: 'Prouvhommes.dureeEssai_le_max' depends on axioms: [propext] -/
#guard_msgs in #print axioms dureeEssai_le_max

/-! ## Temps de travail et congés (P10 à P13) -/

/-! Les journées de travail partitionnent le planning. -/

/-- info: 'Prouvhommes.grouper_flatten' depends on axioms: [propext] -/
#guard_msgs in #print axioms grouper_flatten

/-! Avec le repos quotidien, aucune journée ne compte plus de 13 h de travail. -/

/-- info: 'Prouvhommes.travail_journee_le_13h' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms travail_journee_le_13h

/-! Avec les pauses, on ne travaille jamais 6 h d'affilée. -/

/-- info: 'Prouvhommes.travail_continu_lt_6h' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms travail_continu_lt_6h

/-! La période de référence ne dépasse jamais 26 semaines (6 mois). -/

/-- info: 'Prouvhommes.periodeReference_le_26' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms periodeReference_le_26

/-! Un travailleur de nuit ne travaille jamais plus de 8 h dans une journée. -/

/-- info: 'Prouvhommes.travail_nuit_journee_le_8h' depends on axioms: [propext, Quot.sound] -/
#guard_msgs in #print axioms travail_nuit_journee_le_8h

/-! Chaque règle de santé a un sens : repos quotidien. -/

/-- info: 'Prouvhommes.reposQuotidien_independant' depends on axioms: [propext] -/
#guard_msgs in #print axioms reposQuotidien_independant

/-! Chaque règle de santé a un sens : repos hebdomadaire. -/

/-- info: 'Prouvhommes.reposHebdomadaire_independant' depends on axioms: [propext] -/
#guard_msgs in #print axioms reposHebdomadaire_independant

/-! Chaque règle de santé a un sens : pauses. -/

/-- info: 'Prouvhommes.pauses_independantes' depends on axioms: [propext] -/
#guard_msgs in #print axioms pauses_independantes

/-! Chaque règle de santé a un sens : 48 h en moyenne. -/

/-- info: 'Prouvhommes.moyenne48h_independante' depends on axioms: [propext] -/
#guard_msgs in #print axioms moyenne48h_independante

/-! Chaque règle de santé a un sens : travail de nuit. -/

/-- info: 'Prouvhommes.nuit8h_independante' depends on axioms: [propext] -/
#guard_msgs in #print axioms nuit8h_independante


/-! Une heure supplémentaire est payée au moins au taux normal. -/

/-- info: 'Prouvhommes.paiementHS_ge_normal' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms paiementHS_ge_normal

/-! Le droit à congés n'est jamais inférieur à 20 jours. -/

/-- info: 'Prouvhommes.conges_ge_legal' depends on axioms: [propext] -/
#guard_msgs in #print axioms conges_ge_legal

/-! Pas de rachat des congés pendant le contrat, quels que soient l'accord et le contrat. -/

/-- info: 'Prouvhommes.pas_de_rachat_conges' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms pas_de_rachat_conges

/-! ## Limites et contre-exemples -/

/-! Ces théorèmes ne sont pas des promesses : ils montrent ce que le code ne
garantit pas, ou pourquoi une autre règle a été écartée. -/

/-! La durée minimale ne vaut pas pour la démission : un contrat peut ramener le préavis du salarié à zéro. -/

/-- info: 'Prouvhommes.demission_sans_duree_minimale' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms demission_sans_duree_minimale

/-! Écartée : une courbe d'indemnité qui part à plat est abusable, comme la smoothstep (v0.9) et la rampe. Remplacer ses salariés plus souvent y coûte moins par jour travaillé. -/

/-- info: 'Prouvhommes.depart_plat_abusable' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms depart_plat_abusable

/-! Droit actuel : son indemnité de licenciement est abusable. Deux contrats de 10 ans coûtent 5 mois de salaire à l'employeur, contre 5,83 pour 20 ans d'affilée. -/

/-- info: 'Prouvhommes.droitActuel_abusable' depends on axioms: [propext, Classical.choice, Quot.sound] -/
#guard_msgs in #print axioms droitActuel_abusable

end Prouvhommes
