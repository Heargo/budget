# Libellé personnalisé et suggestions de libellés

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md`

Maquette : `docs/product/maquette/index.html?screen=add` (champ « Libellé » et puces).

## À faire

- Domaine : `lib/domain/labels/label_suggestions.dart`, fonction pure `suggestLabels` (spec, « Calcul des suggestions ») : candidats, regroupement, poids (récence, montant, jour, mois), tri, filtre par texte sans casse ni accents, 4 au plus.
- Application : provider des suggestions sur le dépôt d'opérations existant (pas de nouvelle table) ; `addTransaction`, `addTransfer`, `scheduleEntry`, `scheduleRepeat`, `updateTransaction`, `updateScheduledPayment` reçoivent le libellé choisi (normalisé, vide ⇒ nom de la catégorie ou `transferLabel`).
- Écran Ajout : champ `Key('add.label')` sous les catégories, placeholder, bouton effacer, indication, puces de suggestions (`Key('add.labelSuggestion.<libellé>')`), toucher une puce remplit le champ.
- Modification d'une opération et d'un paiement programmé : préremplissage selon la spec ; champ vide ⇒ le libellé suit la catégorie (corrige le libellé figé sur l'ancienne catégorie) ; libellé modifiable sur une opération verrouillée par la banque.
- Libellés fr / en.

## Critères d'acceptation

- [x] Saisir 12,50 € en Restaurants avec le libellé « Pizza Nonna » : l'opération enregistrée a ce libellé ; il s'affiche dans « Dernières opérations » et la recherche « pizza » de la liste des opérations la trouve.
- [x] Champ vide : le libellé reste le nom de la catégorie (dépense, revenu) ou `transferLabel` (virement), comme avant. « ␠ Pizza␠␠Nonna ␠ » est enregistré « Pizza Nonna ». 61 caractères ne passent pas.
- [x] Virement avec libellé « Épargne vacances » : les deux jambes portent ce libellé.
- [x] Saisie future ou avec répétition et libellé « Netflix » : le paiement programmé et les opérations qu'il crée portent « Netflix ».
- [x] Modifier une opération dont le libellé est le nom de sa catégorie (Courses) : champ vide ; passer en Restaurants et enregistrer ⇒ libellé « Restaurants ». Libellé personnalisé : champ prérempli, gardé si on change de catégorie.
- [x] Opération `bank` verrouillée : le libellé se modifie et s'enregistre sans déverrouiller ; montant et date restent ceux de la banque.
- [x] `suggestLabels` (historique synthétique, saisie un vendredi de novembre) : « Cantine » 20 fois à ~9 € du lundi au jeudi, « Pizza Nonna » 12 fois à ~18 € le vendredi :
  - 9 € ⇒ « Cantine » avant « Pizza Nonna » ; 18 € ⇒ « Pizza Nonna » avant « Cantine » ;
  - à montant et nombre égaux, le libellé du même jour de semaine passe devant ; de même pour le même mois de l'année ; à tout égal, le plus récent passe devant ;
  - exclus : autre catégorie, virements, source `bank`, libellé égal au nom de la catégorie (« restaurants »), plus de 730 jours, après la date de saisie, opération en cours de modification ;
  - « pizza nonna » et « Pizza  Nonna » comptent pour un seul libellé, affiché selon l'occurrence la plus récente ;
  - 4 résultats au plus ; texte « pi » ⇒ « Pizza Nonna » seulement ; « PIZZA » et « pïzza » trouvent « Pizza Nonna » ; texte sans correspondance ⇒ liste vide ; texte égal à une suggestion ⇒ pas de filtre.
- [x] Écran Ajout (DemoData) : en Restaurants, les puces apparaissent ; toucher une puce remplit `add.label` et la marque sélectionnée ; changer le montant réordonne les puces ; Virement : pas de puces ; catégorie sans historique : pas de puces.
- [x] Le focus automatique reste sur le montant à l'ouverture (U01).
- [x] E2E : nouvelle dépense, toucher une suggestion, enregistrer, le libellé s'affiche à l'accueil.

## Baseline

`just test-summary` : 1089 tests, All tests passed!

## Seams

- **`suggestLabels` de `lib/domain/labels/`** (Dart pur, historique synthétique, date de saisie en paramètre) : attrape candidats, exclusions, regroupement, poids (récence, montant, jour, mois), tri, filtre par texte, limite 4 ; rate le branchement à l'écran.
- **Écran Ajout en test widget** (`pumpApp`, `DemoData`, base Drift en mémoire) par `Key('add.label')`, `Key('add.labelSuggestion.<libellé>')` et les textes, puis lecture des opérations / paiements programmés enregistrés dans le dépôt : attrape champ, placeholder, normalisation, longueur max, puces et remplissage, virement (deux jambes), saisie future / répétition, modification (préremplissage, libellé qui suit la catégorie, opération bancaire verrouillée), focus sur le montant ; rate l'app complète.
- **E2E `integration_test/`** : nouvelle dépense, toucher une suggestion, enregistrer, le libellé s'affiche à l'accueil.

## Red

- Fichiers de test : `test/domain/labels/label_suggestions_test.dart`, `test/ui/screens/add/label_test.dart`, `integration_test/custom_label_test.dart`
- Lancer : `export PATH=$HOME/.local/share/flutter/bin:$PATH; timeout 120 flutter test test/domain/labels/label_suggestions_test.dart test/ui/screens/add/label_test.dart` ; `just e2e-file custom_label`
- Signature attendue : `List<String> suggestLabels({required List<Transaction> history, required String categoryId, required String categoryName, Money? amount, required DateTime date, String text = '', String? editingId})` (montant en valeur absolue côté domaine).
- En échec : 
  - `label_suggestions_test.dart` (29 tests) — le fichier ne compile pas : `lib/domain/labels/label_suggestions.dart` et `suggestLabels` n'existent pas.
  - `label_test.dart` (26 tests, groupes field / saving / suggestions / editing) — `Key('add.label')`, les puces `add.labelSuggestion.*`, le titre « Libellé », les indications, « Effacer le libellé » et « Libellés suggérés » n'existent pas à l'écran ; les tests d'enregistrement échouent faute de champ (« No element »), ceux d'édition faute de champ prérempli / modifiable.
  - `custom_label_test.dart` (1 test E2E) — la puce `add.labelSuggestion.Pizza Nonna` est introuvable.

## Green

- Fichiers : `lib/domain/labels/label_suggestions.dart` (nouveau : `suggestLabels`, `resolveLabel`, `maxLabelLength`), `lib/application/labels.dart` (nouveau : `labelSuggestionsProvider`), `lib/ui/screens/add/add_screen.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : `suggestLabels` pur (candidats, regroupement, poids, tri, filtre sans casse ni accents via `normalizeSearch`, 4 au plus) ; provider sur `transactionsProvider`. Écran Ajout : section Libellé (champ `add.label`, effacer, indication, puces `add.labelSuggestion.*`) ; le libellé saisi (normalisé, vide ⇒ catégorie / `transferLabel`) est passé à `addTransaction`, `addTransfer`, `scheduleEntry`, `scheduleRepeat`, `updateTransaction`, `updateScheduledPayment` ; préremplissage en modification (vide si égal au nom de la catégorie), modifiable sur une opération bancaire verrouillée.
- Suite : 1144 réussis / 0 échoué (baseline 1089 ; +55 = les 29 + 26 tests rouges) ; lint propre ; `just e2e-file custom_label` passe.
- Questions ouvertes : (1) la section Libellé reste sous le bloc Compte / Répétition, pas au-dessus : la remettre au-dessus fait échouer 14 tests existants (`repeat_save_test`, `repeat_sheet_test`, `entry_date_test`, `add_screen_test`, `future_entry_test`, dont un chargement qui bloque) et `label_test` « repeated entry » : en vue 800x600, la ligne Répétition passe sous le bouton Enregistrer et ne peut plus être touchée (il faudrait gagner ~50 px ailleurs ou modifier ces tests) ; (2) tant qu'aucune catégorie n'est choisie, pas de nom de catégorie en placeholder (sinon `find.text('Courses')` ambigu dans `add_screen_test` / `default_account_test`). Review : `p.outline` et comparaison normalisée de la puce sélectionnée faits.

## Review

- Verdict : ship (re-revue : p.outline, section remise au-dessus, puce sur espaces réduits, ajouts de test limités à ensureVisible + pumpAndSettle)
- Must fix : `lib/ui/screens/add/add_screen.dart:1333` — couleur `Color(0xFFD5D5DB)` en dur, alors que `context.palette.outline` existe (`palettes.dart:47`) — utiliser `p.outline`. `lib/ui/screens/add/add_screen.dart:~905` — section Libellé placée sous Compte / Répétition, contre la spec (« au-dessus des lignes Compte et Répétition », maquette) — la remettre entre la grille de catégories et `_OptionsBlock`, et faire défiler le test (`tester.ensureVisible(find.text('Répétition'))` dans `_tapText` ou avant le tap) ; le ticket n'impose pas cet ordre inverse, seul le test le subit.
- Consider : placeholder absent tant qu'aucune catégorie n'est choisie (`categoryChosen`) — écart accepté : l'indication « vide : Courses » donne déjà l'info, et les tests du ticket choisissent la catégorie ; sinon préférer `find.descendant` dans `add_screen_test` / `default_account_test`. `add_screen.dart:~1296` — « puce sélectionnée » compare `text.trim()` et non le texte à espaces réduits (spec : sans casse seulement, OK, mais « Pizza  Nonna » ne sélectionne pas). `label_suggestions.dart` — `_collapse` privé et `resolveLabel` dans le domaine : correct ; branche `max(...)==0` redondante avec `wanted == 0`.

## Answer

- **Champ Libellé** dans l'écran Ajout, entre la grille de catégories et les lignes Compte / Répétition (comme la maquette) : `Key('add.label')`, bouton « Effacer le libellé », indication « facultatif · vide : <catégorie> » ou « suggestions : catégorie, montant, date ». Libellé normalisé (espaces), 60 caractères au plus ; vide ⇒ nom de la catégorie ou `transferLabel`. Vaut pour dépense, revenu, virement (deux jambes), saisie future et répétition, modification d'une opération (préremplie, suit la catégorie si vide, modifiable sur une opération bancaire verrouillée) et d'un paiement programmé.
- **Suggestions** : `suggestLabels` (`lib/domain/labels/label_suggestions.dart`, pur) selon la spec (récence, montant, jour, mois ; 2 ans ; hors source `bank` ; 4 au plus ; filtre sans casse ni accents) ; `labelSuggestionsProvider` (`lib/application/labels.dart`). Puces `add.labelSuggestion.<libellé>`, la puce égale au champ est sélectionnée.
- Écart accepté à la review : pas de placeholder tant qu'aucune catégorie n'est explicitement choisie (l'indication donne l'information).
- Tests existants : `ensureVisible` ajouté avant les taps de « Répétition », « Compte », « Compte courant » (add_screen, repeat_save, repeat_sheet, entry_date, future_entry, label, accounts/edit_account_button, accounts/account_order, integration_test/repeat), parce que la section remise à sa place repousse ces lignes sous le bouton Enregistrer en vue de test 800x600. Assertions inchangées.
- Vérifié : `flutter test` 1144 réussis (baseline 1089) ; `just lint` propre ; E2E `custom_label`, `repeat`, `add_expense` passent. Suite E2E complète : à la fin de la série de tickets (demande de l'utilisateur).
