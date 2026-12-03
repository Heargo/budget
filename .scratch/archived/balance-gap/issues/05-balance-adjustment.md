# Correction d'écart : avant la période, ajustement de solde et fin

Status: resolved
Type: task
Blocked by: Q04
UI: oui

Spec : `../spec.md` (Actions : Avant la période, Ajuster le solde, Terminer).

## À faire

- Carte « X € restent inexpliqués » quand la part « avant la période » n'est pas nulle : **Remonter d'un mois** (masqué quand la banque ne fournit plus rien, avec le texte « La banque ne fournit pas d'historique plus ancien ») et **Ajuster de ±X €** (`gap.adjust`, dialogue de confirmation avec le choix de la catégorie : Divers par défaut pour une dépense, Autre revenu pour un revenu).
- `TransactionSource.adjustment` : migration Drift (valeur de texte, pas de colonne nouvelle), sauvegarde JSON (export / restauration). L'ajustement compte partout comme une dépense ou un revenu ordinaire (solde, dépenses, budget, statistiques, prévisions) ; il est seulement exclu du rapprochement : jamais `MissingEntryItem` à la synchro, jamais « absente de la banque » au pointage. Badge « Ajustement » dans Opérations et sur l'accueil.
- Bouton **Terminer · écart expliqué** (`gap.finish`) quand l'écart est expliqué : `finish()` de Q02, retour à Régularisation, la carte Écart de solde est traitée (« Écart expliqué · N saisies en attente à la banque »).

## Critères d'acceptation

- [x] Démo, novembre : carte « 45,00 € restent inexpliqués » ; Remonter d'un mois ⇒ Decathlon apparaît en manquante, la carte disparaît.
- [x] Ajuster de −45,00 € (catégorie Divers) ⇒ opération d'ajustement datée d'aujourd'hui, solde −45,00 €, dépenses du mois et Divers +45,00 € dans l'accueil et les statistiques.
- [x] Un ajustement de plus de 7 jours sans transaction bancaire ⇒ aucune « saisie non trouvée » à la synchro.
- [x] Sauvegarde puis restauration : l'ajustement revient avec sa source.
- [x] Après traitement de toutes les lignes : pastille « Écart expliqué », bouton Terminer ; Terminer ⇒ retour à Régularisation, carte traitée, paires pointées enregistrées en `matched`.
- [x] E2E : parcours complet de la démo jusqu'à Terminer.

## Baseline

`just test-summary` : `+1408` attendu après Q04 (`+1405 -4` mesuré avant la correction de 3 tests faux de Q04, verts ensuite ; `spreadsheet_parser_test` « blank row » instable sous charge).

## Seams

1. **Domaine et application avec `TransactionSource.adjustment`** (Dart pur et `ProviderContainer`, Drift en mémoire, `Clock` fixe) : `reconcile` / synchro (`sync.dart`) ⇒ jamais de `MissingEntryItem` pour un ajustement ; `pointAccount` ⇒ jamais « absente de la banque » ; sauvegarde JSON export puis restauration ⇒ la source revient ; l'ajustement compte comme une dépense ordinaire dans le solde, les dépenses du mois et les statistiques par catégorie ; migration Drift si nécessaire (test de migration existant). Rate : l'écran.
2. **`GapScreen` en test widget** (harnais `pumpGapScreen` / `gapHarness`) : carte « 45,00 € restent inexpliqués », Remonter d'un mois (Decathlon en manquante, carte disparue ; masqué avec « La banque ne fournit pas d'historique plus ancien »), Ajuster (`gap.adjust`, dialogue, catégorie Divers / Autre revenu, opération du jour), pastille « Écart expliqué » et Terminer (`gap.finish`, retour, carte Écart de solde traitée, paires `matched`) ; badge « Ajustement » dans Opérations et sur l'accueil. Rate : le rendu desktop réel.
3. **E2E `integration_test/gap_review_test.dart`** : parcours complet de la démo jusqu'à Terminer. Lancé avec la suite E2E complète en fin de série.

## Red

- Fichiers de test : `test/domain/reconciliation/adjustment_test.dart`, `test/application/balance_adjustment_test.dart`, `test/ui/screens/gap/gap_adjustment_test.dart`, `integration_test/gap_review_test.dart` (3e test ajouté, non lancé ; compile à `TransactionSource.adjustment` près)
- Lancer : `timeout 120 flutter test test/domain/reconciliation/adjustment_test.dart test/application/balance_adjustment_test.dart test/ui/screens/gap/gap_adjustment_test.dart`
- En échec : les 3 fichiers (3 + 4 + 9 tests) ne compilent pas — `TransactionSource.adjustment` n'existe pas ; une fois ajouté, ils échouent sur le comportement manquant :
  - adjustment_test : jamais absente (> 5 j), jamais en attente (aujourd'hui), l'écart est expliqué avec un ajustement du jour
  - balance_adjustment_test : jamais `MissingEntryItem` à la synchro ; part « avant la période » à 0 dans le pointage ; export puis restauration gardent la source ; solde, dépenses du mois (2 087,57 €) et Divers (45,00 €)
  - gap_adjustment_test : carte « 45,00 € restent inexpliqués » ; Remonter d'un mois (Decathlon, carte disparue) ; message « La banque ne fournit pas d'historique plus ancien » ; dialogue `gap.adjust` / `gap.adjust.confirm` (Divers, annuler, changer de catégorie, +55,00 € Autre revenu `cat-other-income`) ; Terminer `gap.finish` (carte « Écart expliqué · 2 saisies en attente à la banque », paires `matched`/`done`) ; badge « Ajustement » dans Opérations et sur l'accueil
- Conventions à respecter au green : clé `gap.adjust.confirm` (bouton de confirmation du dialogue), bouton « Annuler », libellé « Ajustement de solde », boutons « Ajuster de −45,00 € » / « Ajuster de +55,00 € », « Remonter d'un mois » présent aussi dans la carte (2 occurrences avec le segment Période).

## Green

- Fichiers : `lib/domain/model/transaction_source.dart`, `lib/domain/reconciliation/gap_review.dart`, `lib/application/gap_review.dart`, `lib/application/sync.dart`, `lib/ui/widgets/source_badge.dart`, `lib/ui/screens/sync/sync_screen.dart`, `lib/ui/screens/gap/gap_screen.dart`, `lib/ui/screens/gap/gap_before_card.dart` (nouveau), `lib/ui/screens/gap/gap_adjust_dialog.dart` (nouveau), `lib/l10n/app_{fr,en}.arb`
- Changement : `TransactionSource.adjustment` (texte en base : pas de bump Drift ; sauvegarde JSON via le nom de la source, restauration vérifiée) ; `pointAccount` exclut les ajustements du pointage (ni en attente, ni absents, ni appariés) ; `GapReviewNotifier.adjust` et `finish` (ajoute un `ResolvedItem` avec le nombre de saisies en attente, texte « Écart expliqué · N saisies en attente à la banque ») ; carte « X restent inexpliqués » (Remonter d'un mois / message sans historique / Ajuster de ±X), dialogue de confirmation avec catégorie, bouton `gap.finish`, badge « Ajustement ». La synchro ignorait déjà les sources autres que manual/imported.
- Suite : `+1421 -4` (3 tests rouges du ticket restent en échec, voir ci-dessous ; 1 instable `spreadsheet_parser_test` « blank row »). Les 4 tests de domaine et d'application passent ; gap_adjustment_test : 6 sur 9. Lint propre, aucun fichier de test modifié.
- Questions ouvertes :
  - `gap_adjustment_test.dart` (lignes 16-17, 161, 40-41) attend une espace ASCII avant `€` (`'45,00 € restent inexpliqués'`, `'Ajuster de −45,00 €'`, `'Ajuster de +55,00 €'`), alors que `Money.format` produit une espace insécable U+00A0 (règle du dépôt, autres tests de gap). Octets vérifiés : le littéral du test est U+0020. Tests 1 et 4 (`+55`) échouent pour cette seule raison ; correction : mettre U+00A0 dans les littéraux.
  - Test « Terminer » (ligne 208) et E2E `integration_test/gap_review_test.dart` (lignes 165-170) tapent « Supprimer » sur `a5` sans confirmer le dialogue « Supprimer cette opération ? », alors que `gap_actions_test.dart` (lignes 292-298, vert) exige ce dialogue pour la même ligne. Le dialogue reste ouvert, la saisie `a5` n'est pas supprimée (« 2 points à traiter »). Il faut ajouter un tap sur le bouton « Supprimer » du dialogue dans les deux tests.

## Review

- Verdict : ship
- Must fix : aucun. Tests rouges du ticket (gap_adjustment + domaine + application + tout test/ui/screens/gap) : 43 verts ; analyze et format propres. Aucun filtre par `TransactionSource` n'exclut l'ajustement du solde, des dépenses, du budget, des statistiques ni des prévisions (seuls `sync.dart:158` et `pointAccount` l'écartent, du rapprochement). Pas de bump Drift (colonne texte, `byName`). Sauvegarde : source écrite et lue en chaîne brute, restauration testée. Pas de secret dans le diff. E2E `gap_review_test` non lancé (prévu en fin de série).
- Consider :
  - `lib/application/entry.dart:116`, `lib/ui/screens/add/add_screen.dart:99` — un ajustement est traité comme « fixé par la banque » (montant/date verrouillés, message trompeur) car seuls manual/imported sont libres — autoriser `adjustment` si on veut pouvoir corriger un ajustement.
  - `lib/domain/labels/label_suggestions.dart:47` — le libellé « Ajustement de solde » peut être suggéré comme libellé d'historique ; exclure `adjustment` des suggestions.
  - `lib/ui/screens/gap/gap_adjust_dialog.dart:11-12` — ids `cat-misc` / `cat-other-income` en dur ; ok pour le défaut demandé, repli sur la première catégorie sinon.

## Answer

- `TransactionSource.adjustment` : valeur stockée en texte (lecture par `byName`), donc pas de bump Drift ; exportée et restaurée telle quelle par la sauvegarde JSON. Elle compte partout comme une opération ordinaire (solde, dépenses, budget, statistiques, prévisions) ; seuls la synchro (qui ne rapproche que manual / imported) et `pointAccount` l'écartent.
- `GapReviewNotifier.adjust` crée l'opération « Ajustement de solde » du jour (dépense en Divers ou revenu en Autre revenu par défaut, catégorie au choix) ; `finish` ferme la carte Écart de solde avec « Écart expliqué · N saisies en attente à la banque ».
- UI : `gap_before_card.dart` (carte « X € restent inexpliqués », Remonter d'un mois ou « La banque ne fournit pas d'historique plus ancien », `gap.adjust`), `gap_adjust_dialog.dart` (confirmation, `gap.adjust.confirm`), bouton `gap.finish` avec retour à Régularisation, badge « Ajustement » (`source_badge.dart`).
- Vérifié : tests gap, application et domaine du rapprochement +112 verts (16 nouveaux) ; `just test-summary` +1421 -4 avant la correction de 3 tests faux (espace insécable, dialogue de suppression non confirmé), verts ensuite ; échecs restants connus instables sous charge. `just lint` propre. **Suite E2E complète : +58, tout passe**, dont les trois parcours de la correction d'écart (Q03, Q04, Q05). Review : ship.
