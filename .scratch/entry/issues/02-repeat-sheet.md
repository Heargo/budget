# Feuille Répétition

Status: ready-for-agent
Type: task
Blocked by: S01, M02
UI: oui

Spec: `../spec.md` (Feuille Répétition)

## À faire

- Feuille du spec, état local de saisie ; résumé construit depuis `describe.dart` (M02) et l10n.
- Enregistrer une opération répétée : opération du jour + `ScheduledPayment` (début à la prochaine échéance).

## Critères d'acceptation

- [ ] Résumé « Tous les 10 jours » + Fin « Après 3 fois » → « Tous les 10 jours · 3 fois, dernière le 17 déc. 2026 » et prochaines « 27 nov. · 7 déc. · 17 déc. ».
- [ ] Fin « À une date » + 12 fois « + » → « jusqu'au 27 nov. 2027 (13 fois) » pour un mensuel.
- [ ] Unité semaines, N = 3 → « Tous les 3 semaines » ; N = 1 → « Chaque semaine ».
- [ ] Enregistrer un mensuel 9,99 crée 1 transaction le 27/11 et 1 paiement programmé dont la première échéance est le 27/12.
- [ ] E2E : Ajout → Répétition → Tous les X jours, 10 → Après N fois → Valider → la ligne Répétition affiche le résumé.
