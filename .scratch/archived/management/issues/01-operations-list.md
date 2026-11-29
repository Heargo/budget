# Liste des opérations : filtrer, modifier, supprimer

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Liste des opérations)

## À faire

- Nouvel écran `lib/ui/screens/operations/operations_screen.dart`, poussé depuis l'accueil par le lien « Tout voir » (`Key('home.operations.all')`) à côté du titre « Dernières opérations ».
- Provider de la liste filtrée dans `lib/application/` : mois, compte, type (tout, dépenses, revenus, virements), recherche (libellé et nom de catégorie, sans accents ni casse). Un virement donne une seule ligne (« Courant → Joint »). Groupes par jour, total des dépenses par jour et total filtré.
- Ligne : `Key('operations.row.<id>')` (pour un virement, l'id du mouvement débiteur), icône de catégorie, libellé, catégorie · compte, badge de source, montant signé. Toucher → `AddScreen(editing: t)` ; balayage vers la gauche → confirmation → `deleteTransaction`.
- Filtres : sélecteur de mois (celui de U03), pastilles de compte (`Key('operations.account.<id>')`, initialisées sur le filtre de l'accueil), segments de type (`Key('operations.type.<expense|income|transfer|all>')`), champ de recherche (`Key('operations.search')`). Liste vide : message « Aucune opération ».
- Écran Ajout en modification d'une opération `bank` / `matched` : bandeau `Key('edit.bankBanner')` « Validée par la banque », bouton « Modifier quand même » (`Key('edit.unlock')`) qui, après confirmation, déverrouille montant et date. `updateTransaction` accepte alors le changement (paramètre explicite, par exemple `overrideBank: true`) ; sans lui, le refus de S04 reste.
- Confirmation de suppression d'une opération `bank` / `matched` (liste et écran Ajout) : texte d'avertissement propre (relevé bancaire, pas recréée par la synchro, solde décalé).
- Libellés dans `app_fr.arb` et `app_en.arb`. Marge basse de U04.

## Critères d'acceptation

- [ ] « Tout voir » ouvre Opérations sur le mois et le compte de l'accueil ; novembre 2026, tous comptes : 14 opérations groupées par jour, la plus récente en haut (« Boulangerie » sous « Aujourd'hui »).
- [ ] Filtre Joint : 4 opérations ; type Revenus : seulement « Salaire » ; recherche « pharma » : les deux « Pharmacie » ; recherche « courses » trouve aussi les opérations de la catégorie Courses.
- [ ] Un virement saisi de Courant vers Joint apparaît une seule fois, avec le sens « Courant → Joint » ; le supprimer supprime ses deux mouvements.
- [ ] Le total filtré est la somme des dépenses visibles.
- [ ] Toucher « Boulangerie » ouvre la modification ; changer le montant met à jour la liste et le total.
- [ ] Balayer « Boulangerie » puis confirmer la supprime, sans avertissement banque ; balayer « Auchan » (`bank`) montre l'avertissement banque avant de supprimer.
- [ ] Ouvrir « Carrefour City » (`matched`) : bandeau « Validée par la banque », montant verrouillé ; « Modifier quand même » + confirmation le déverrouille, et l'enregistrement change le montant en base, source inchangée.
- [ ] `updateTransaction` refuse toujours un changement de montant sur `bank` / `matched` sans le déverrouillage explicite.
- [ ] E2E : ouvrir Opérations, chercher « boulangerie », la supprimer.

## Baseline

`just test-summary` : 584 tests, All tests passed!

## Seams

- **Provider de `lib/application/`** (liste filtrée des opérations, `updateTransaction(overrideBank:)`, `deleteTransaction`) dans un `ProviderContainer`, Drift en mémoire, `DemoData`, `Clock` fixe : attrape filtres (mois, compte, type, recherche sans accents ni casse), virement en une ligne, groupes par jour, totaux, refus/déverrouillage banque ; rate le rendu et les gestes.
- **Écran `OperationsScreen` et `AddScreen` en test widget** (`pumpApp`, `DemoData`) par les `Key` du ticket : attrape « Tout voir », filtres, lignes, toucher → modification, balayage → confirmation (avec ou sans avertissement banque), bandeau « Validée par la banque » et « Modifier quand même » ; rate l'intégration complète de l'app.
- **E2E `integration_test/`** : ouvrir Opérations, chercher « boulangerie », la supprimer ; attrape le parcours sur l'app réelle, rate les cas limites.

## Red

- Fichiers de test : `test/application/operations_list_test.dart`, `test/ui/screens/operations/operations_screen_test.dart`, `integration_test/operations_test.dart`
- Lancer : `flutter test test/application/operations_list_test.dart test/ui/screens/operations/operations_screen_test.dart` ; `just e2e-file operations`
- API attendue (inventée par les tests) : `lib/application/operations.dart` exporte `operationsProvider` (`FutureProvider.family<OperationsView, OperationsFilter>`), `OperationsFilter({month, account = AccountFilter.all(), type = OperationType.all, query = ''})` (avec égalité), `enum OperationType { all, expense, income, transfer }`, `OperationsView { days, total }` (total des dépenses, positif), `OperationDay { day, expenses, rows }` (expenses positif), `OperationRow { id, transaction, toAccountId }` (pour un virement, `transaction` et `id` = mouvement débiteur) ; `updateTransaction(overrideBank: bool)` ; `lib/ui/screens/operations/operations_screen.dart` exporte `OperationsScreen`. Sous-titre de ligne : « Catégorie · nom court du compte » ; virement affiché « Courant → Joint ». Dialogues de suppression : bouton « Supprimer », avertissement banque contenant « relevé bancaire » ; confirmation de déverrouillage : bouton « Modifier quand même ».
- En échec : 3 fichiers, tous les tests (15 + 18 + 1 E2E)
  - `operations_list_test.dart` (15 tests) — ne compile pas : `operations.dart`, `operationsProvider`, `OperationsFilter`, `OperationType`, `overrideBank` n'existent pas
  - `operations_screen_test.dart` (18 tests) — ne compile pas : `operations_screen.dart` / `OperationsScreen` absents
  - `operations_test.dart` (E2E) — échoue : pas de `Key('home.operations.all')` à l'accueil

## Green

- Fichiers : `lib/domain/operations/operations_list.dart`, `lib/application/operations.dart`, `lib/application/entry.dart`, `lib/ui/screens/operations/operations_screen.dart`, `lib/ui/widgets/{operation_dialogs,month_picker,account_pill}.dart`, `lib/ui/screens/{add/add_screen,dashboard/home_screen}.dart`, `lib/ui/shell.dart`, `lib/ui/widgets/{section_header,segmented_toggle}.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : logique de liste (filtres, recherche sans accents, virement en une ligne, groupes par jour, totaux) en fonction pure dans le domaine, exposée par `operationsProvider` ; `updateTransaction(overrideBank:)` ; écran Opérations (pastilles, segments, recherche, balayage + confirmation avec avertissement banque) ; AddScreen : bandeau « Validée par la banque », « Modifier quand même » + confirmation, avertissement banque à la suppression. Le sélecteur de mois et la pastille de compte de l'accueil passent dans `ui/widgets/` ; l'accueil ouvre Opérations via un callback du shell (`test/architecture_test.dart` interdit l'import entre écrans).
- Suite : 613 réussis / 4 échoués (baseline 584 réussis, 0 échoué, hors 33 nouveaux tests dont 29 passent). E2E `operations` passe, lint propre, aucun fichier de test modifié. Les 4 échecs sont dans `operations_screen_test.dart` (« a row shows… », « it opens on the Home account filter… », « the filtered total… », « touching Boulangerie… »).
- Questions ouvertes :
  - Test faux : les littéraux `spentAll = '2 042,57 €'`, `spentJoint`, `'−23,40 €'`, `'2 043,37 €'` contiennent des espaces ASCII (0x20) alors que le commentaire du test annonce U+202F (milliers) et U+00A0 (avant €), que `Money.format` produit bien (les tests de l'accueil l'utilisent). À corriger dans le test (espaces insécables), pas dans le code.
  - Libellé du lien : le ticket demande « Tout voir », mais `home_screen_test.dart` et `stats/categories_test.dart` exigent un seul `find.text('Tout voir')` à l'accueil. Le lien Opérations s'appelle donc « Voir tout » / « View all » (`operationsSeeAll`, `Key('home.operations.all')`) ; à trancher.

## Review

- Verdict : fix first
- Must fix : lib/ui/screens/operations/operations_screen.dart:284 — couleur en dur `Color(0xFFEDEDF0)` (règle : couleurs via la palette), recopiée de dashboard/summary_sections.dart:208 — utiliser une couleur de `context.palette` (ou un token partagé) aux deux endroits
- Consider :
  - operations_screen.dart:283-288 — la table source → (badge, couleur) est dupliquée avec summary_sections.dart:207-212 ; extraire un widget/fonction partagé `SourceBadge` dans `ui/widgets/`
  - operations_screen.dart:289-294 — le titre/sous-titre d'un virement (« Courant → Joint », libellé) est de la logique d'affichage dans le build ; à sortir en fonction pure
  - lib/application/operations.dart — recalcul complet à chaque frappe de recherche (pas de debounce) ; acceptable à cette échelle
  - Libellé « Voir tout » au lieu de « Tout voir » : écart assumé avec le ticket (tests existants) ; mettre à jour le ticket/spec
- Vérifié : 617 tests verts, analyze propre, format propre ; domaine pur ; `overrideBank` explicite (refus de S04 conservé) ; clés FR/EN présentes ; pas de secret ni de `DateTime.now()` ajouté.

## Answer

- Écran Opérations (`lib/ui/screens/operations/operations_screen.dart`) ouvert depuis l'accueil par `Key('home.operations.all')`, via un callback du shell (les écrans ne s'importent pas entre eux, `test/architecture_test.dart`).
- Liste filtrée en fonction pure (`lib/domain/operations/operations_list.dart`) exposée par `operationsProvider` (`lib/application/operations.dart`) : mois, compte, type, recherche sans accents ni casse sur libellé et catégorie, virement en une ligne « Courant → Joint », groupes par jour, totaux des dépenses.
- `updateTransaction(overrideBank: true)` déverrouille montant et date d'une opération `bank` / `matched` ; sans lui, le refus de S04 reste. Bandeau « Validée par la banque », « Modifier quand même » avec confirmation, avertissement banque à la suppression (liste et écran Ajout).
- `MonthPicker`, `AccountPill` et `SourceBadge` (couleurs de la palette) passent dans `lib/ui/widgets/`.
- Décision : le lien s'appelle « Voir tout » (`operationsSeeAll`) et non « Tout voir », pour ne pas doubler le « Tout voir » déjà exigé à l'accueil par les tests existants.
- Vérifié : 617 tests verts (baseline 584), `just lint` propre, suite E2E.
