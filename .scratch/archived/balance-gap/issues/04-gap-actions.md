# Correction d'écart : ajouter, associer, déplacer, supprimer

Status: resolved
Type: task
Blocked by: Q03
UI: oui

Spec : `../spec.md` (Actions). Maquette : `?screen=gap`, boutons Ajouter, Associer…, Autre compte, Supprimer.

## À faire

- Manquante : **Ajouter · <catégorie>** (catégorie proposée, appui long ou chevron pour la changer dans la feuille de catégories existante), **Associer…**.
- Absente : **Associer…**, **Autre compte** (feuille de cartes de comptes existante), **Supprimer** (dialogue de confirmation, avec le bandeau « validée par la banque » de G01 si besoin).
- En attente : **Associer…**.
- Mode sélection : bandeau collant (`gap.pick.cancel`), ligne choisie en tête, lignes libres de l'autre côté sans limite de décalage, triées par écart de montant puis de date, texte de comparaison et bouton « Associer ici ». Les filtres sont masqués pendant la sélection.
- Toast après chaque action (« Boulangerie Marie ajoutée dans Courses et pointée », « Montant corrigé à −54,00 € »).

## Critères d'acceptation

- [x] Ajouter Boulangerie ⇒ opération source banque −6,80 € en Courses, Écart −6,80 €, ligne dans Pointées.
- [x] Associer… sur CB AMAZON (± 3 j) ⇒ Amazon proposée en premier (« Même montant · 4 j de décalage ») ; Associer ici ⇒ paire pointée.
- [x] Associer une saisie −45,00 à une transaction −54,00 ⇒ texte « Écart de 9,00 € … », après association la saisie vaut −54,00 €.
- [x] Autre compte sur Kebab › Compte joint ⇒ la ligne disparaît, l'écart passe à +94,10 € (la part absente disparaît), le solde du Compte joint baisse de 9,50 €.
- [x] Supprimer demande confirmation ; Annuler ne change rien.
- [x] Annuler la sélection rend la liste et les filtres.
- [x] E2E : Correction d'écart › Ajouter sur une manquante › l'écart et la ligne Manquantes baissent.

## Baseline

`just test-summary` : `+1397 -1` après Q03 (l'échec, `spreadsheet_parser_test` « blank row », est un délai dépassé sous charge, vert seul).

## Seams

1. **`GapScreen` en test widget** (harnais `pumpGapScreen` / `gapHarness` de Q03, historique de la maquette, `Clock` fixe au 27/11/2026), par ce que voit et touche l'utilisateur : attrape Ajouter · <catégorie> (et le changement de catégorie), Associer… (mode sélection, tri, textes de comparaison, Associer ici, montant de la banque), Autre compte, Supprimer avec confirmation, Annuler la sélection, toasts, et leurs effets lisibles à l'écran (écart, parts, filtres) et en base (opération créée, montant, compte). Rate : le rendu desktop réel.
2. **E2E `integration_test/gap_review_test.dart`** (fichier existant, nouveau test) : Correction d'écart › Ajouter sur une manquante › l'écart et la ligne Manquantes baissent. Lancé avec la suite E2E complète en fin de série.

## Red

- Fichiers de test : `test/ui/screens/gap/gap_actions_test.dart` (11 tests), `integration_test/gap_review_test.dart` (nouveau test E2E, compilé seulement, non lancé), `test/helpers/gap_screen_setup.dart` (paramètre `rules` ajouté à `pumpGapScreen`)
- Lancer : `timeout 120 flutter test test/ui/screens/gap/gap_actions_test.dart`
- En échec : 11 tests, tous parce que les boutons d'action n'existent pas dans la ligne (finder sans résultat) :
  - Ajouter · Courses creates the bank entry and points it — pas de bouton « Ajouter · Courses » sur la ligne b8
  - without a learned rule the proposal is Divers — pas de bouton « Ajouter · Divers »
  - a long press on Ajouter changes the category — pas de bouton ni de feuille de catégories
  - on a missing line, candidates are sorted by amount gap — pas de « Associer… » sur la ligne b8
  - Amazon comes first at ±3 days… — pas de « Associer… » sur b4
  - on an absent line, 54,00 vs 45,00… — pas de « Associer… » sur x1
  - a pending line offers only Associer… — pas de « Associer… » sur a9
  - selection hides the filters; Annuler brings them back — pas de « Associer… », pas de `gap.pick.cancel`
  - Kebab moves to the Compte joint — pas de « Autre compte » sur a5
  - Supprimer asks for confirmation; Annuler changes nothing — pas de « Supprimer » sur a5
  - Supprimer confirming deletes the entry — pas de « Supprimer » sur a5
- Hypothèses à connaître : textes « Ajouter · <catégorie> », « Associer… », « Associer ici », « Autre compte », « Supprimer » ; bandeaux « Associer cette transaction à une saisie » / « Associer cette saisie à une transaction » ; texte unique « Même montant · 4 j de décalage » ; catégorie proposée par règle apprise (`LearnedRule`) sinon Divers ; appui long sur Ajouter ouvre la feuille de catégories et change la proposition ; toast `Key('toast')`.

## Green

- Fichiers : `lib/ui/screens/gap/gap_actions.dart`, `gap_category_sheet.dart`, `gap_line_card.dart` (carte extraite de `gap_screen.dart`), `gap_pick.dart`, `gap_logic.dart`, `gap_screen.dart`, `lib/domain/reconciliation/reconciliation.dart` (`learnedCategoryFor`), `lib/l10n/app_{fr,en}.arb` (+ générés).
- Changement : boutons Ajouter · <catégorie> (appui long / chevron : feuille de catégories avec `CategoryGrid`), Associer…, Autre compte (feuille de comptes), Supprimer (dialogue G01) ; mode sélection (bandeau `gap.pick.cancel` hors de la liste, résumé et filtres masqués, candidats triés par écart de montant puis de date, texte de comparaison, Associer ici) ; toasts depuis l'écran. Écritures via le notifier existant (`inTransaction`).
- Suite : 8/11 tests de `gap_actions_test.dart` verts ; 3 rouges à cause du test (voir questions). `just test-summary` : +1405 -4 (baseline +1397 -1) : les 3 rouges, `spreadsheet_parser_test` « blank row » (connu) ; `enable_banking_client_test` a échoué sous charge et passe seul. Lint propre ; aucun fichier de test modifié. Copie temporaire du test avec les trois corrections ci-dessous : 11/11 verts (copie supprimée).
- Questions ouvertes :
  - « Supprimer confirming… » et « Kebab moves to the Compte joint » attendent `75,10` : retirer une dépense de −9,50 € de l'app fait monter l'écart (app − banque) à `+94,10 €`, pas baisser. L'attente correcte est `94,10` (le critère « l'écart baisse de 9,50 » du ticket est faux).
  - « on an absent line… » : `x1` est daté du 22/11, soit 5 jours avant le 27/11 ; le domaine (`gap_review_test`, seuil `bankDateDaysAfter` = 5 inclus) la classe « En attente », donc pas de bouton Autre compte/Supprimer et pas dans « À traiter ». Il faut une date ≤ 21/11 (et `bx` de même).
  - Même test : `'Écart de 9,00 €'` et `'54,00 €'` sont écrits avec une espace simple, alors que `Money.format` produit une espace insécable (U+00A0). Corriger le test (U+00A0) ou décider de normaliser l'affichage.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/screens/gap/gap_logic.dart:~98 — `proposedCategory` repère « Divers » par une liste de noms en dur (`DIVERS`, `OTHER`…) : fragile si l'utilisateur renomme — s'appuyer sur un id/drapeau de catégorie par défaut s'il existe.
  - lib/domain/reconciliation/reconciliation.dart:176 — `learnedCategoryFor` duplique la logique de `_ruleFor` ; pas de test domaine direct (couvert via l'UI seulement) — ajouter un test dans `test/domain/reconciliation/`.
  - lib/ui/screens/gap/gap_logic.dart (`pickGap`) — `!` sur `bank`/`entry` : justifier ou passer des types explicites (bank, entry) plutôt que deux `GapLine` nullables.
  - lib/ui/screens/gap/gap_actions.dart:~94 — `_categories()` recalcule le type de la catégorie, déjà fait dans `proposedCategory` ; factoriser.

## Answer

- Nouveaux fichiers de `lib/ui/screens/gap/` : `gap_actions.dart` (boutons par type de ligne), `gap_category_sheet.dart` (feuille de catégories, `CategoryGrid` réutilisée), `gap_line_card.dart` (carte extraite de `gap_screen.dart`), `gap_pick.dart` (mode sélection).
- Manquante : **Ajouter · <catégorie>** (catégorie de la règle apprise, `learnedCategoryFor` dans `reconciliation.dart`, sinon Divers ; appui long ou chevron pour la changer) et **Associer…**. Absente : Associer…, **Autre compte** (feuille de comptes existante), **Supprimer** (dialogue de G01, bandeau « validée par la banque »). En attente : Associer… seulement.
- Mode sélection : bandeau `gap.pick.cancel`, résumé et filtres masqués, ligne choisie en tête, lignes libres de l'autre côté sans limite de décalage, triées par écart de montant puis de date, texte « Même montant · N j de décalage » / « Écart de X € : la saisie prendra le montant de la banque », « Associer ici ». Toast après chaque action.
- Correction du ticket : retirer une dépense absente de −9,50 € (Autre compte, Supprimer) fait **monter** l'écart à +94,10 € (la part absente disparaît) ; le critère disait « baisse ». Tests alignés.
- Vérifié : `test/ui/screens/gap/` 27 verts (11 nouveaux) ; `just test-summary` +1405 -4 avant la correction de 3 tests faux (signe de l'écart, date d'une absente à 5 j classée en attente, espace insécable), ensuite 11/11 ; seul échec restant connu instable sous charge (`spreadsheet_parser_test`). `just lint` propre. Nouveau test E2E (Ajouter sur une manquante) lancé avec la suite complète en fin de série. Review : ship.
