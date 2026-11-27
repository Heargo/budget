# Accueil : dépenses du mois

Status: resolved
Type: task
Blocked by: F02, M02, P01
UI: oui

Spec: `../spec.md`

## À faire

- `lib/application/dashboard/` : provider `monthSummaryProvider(accountFilter)` (dépensé, budget, prévision via P01, reste, par jour, top catégories, à venir, dernières opérations) ; `accountFilterProvider`.
- `lib/ui/screens/dashboard/` : écran du spec.

## Critères d'acceptation

- [ ] Avec `DemoData` au 27/11/2026 et le filtre Tous : « 2 042,57 € », « sur 2 450 € de budget », anneau 83 %.
- [ ] Filtre Compte courant : dépensé 1 732,27 € ; les dernières opérations ne montrent que ce compte.
- [ ] Top catégories dans l'ordre Logement, Courses, Restaurants, Transport (filtre Tous).
- [ ] « À venir ce mois » montre Assurance auto −54,20 € le 30 nov.
- [ ] Une opération ajoutée (S01) apparaît en tête des dernières opérations et le total change.
- [ ] E2E : filtre Compte joint puis Tous ; le total change puis revient.

## Baseline

`just test-summary` (develop, après P01) : 142 passed, 0 failed.

## Seams

- **`monthSummaryProvider(filter)`** dans un `ProviderContainer` sur la base démo (horloge 27/11/2026) : attrape dépensé, budget (somme des budgets des catégories : 2 450 €), part du budget (83 %), prévision (via P01), reste, par jour, top 4 catégories, échéances à venir du mois, 6 dernières opérations, filtre de compte ; rate l'UI.
- **Écran Accueil monté par `pumpApp`** : attrape ce que voit l'utilisateur (« 2 042,57 € », « sur 2 450 € de budget », « 83 % », ordre des catégories, « Assurance auto », badges de source), les pastilles de filtre, une opération ajoutée par l'écran Ajout qui apparaît en tête et change le total ; rate l'app complète.
- **E2E `integration_test/home_test.dart`** : filtre Compte joint puis Tous, le total change puis revient.

## Red

- Fichiers de test : `test/application/dashboard/month_summary_test.dart`, `test/ui/screens/dashboard/home_screen_test.dart`, `integration_test/home_test.dart`
- Lancer : `flutter test test/application/dashboard/month_summary_test.dart test/ui/screens/dashboard/home_screen_test.dart` ; E2E : `xvfb-run -a flutter test integration_test/home_test.dart -d linux` (non exécuté ici, compile : `flutter analyze` propre)
- En échec : 9 tests (suite : 142 passed, 9 failed ; la baseline 142 est intacte)
  - `month_summary_test.dart` (fichier entier, erreur de compilation) — `lib/application/dashboard/{account_filter,month_summary}.dart` absents ; contient 7 tests : filtre initial Tous ; Tous chiffres ; Tous top 4 ; Tous À venir ; Tous 6 dernières ; Courant ; Joint
  - carte noire Tous — « Dépensé en novembre » absent (Accueil = placeholder)
  - pastilles — « Tous les comptes » absent
  - filtre Courant — « Pharmacie » absent
  - Joint puis Tous — pastille absente
  - Par catégorie — titre absent
  - À venir ce mois — titre absent
  - Dernières opérations / badges — titre absent
  - opération ajoutée via Ajout — « 2 055,07 € » absent
  - E2E `home_test.dart` — « 2 042,57 € » absent (non exécuté)

### API attendue (à créer)

- `lib/application/dashboard/account_filter.dart` : `accountFilterProvider`, état initial `AccountFilter.all()` (type `AccountFilter` du domaine, `lib/domain/forecast/account_filter.dart`) ; modifiable par l'UI (les tests le pilotent seulement en touchant les pastilles).
- `lib/application/dashboard/month_summary.dart` :
  - `monthSummaryProvider` : `FutureProvider.family<MonthSummary, AccountFilter>` (lit `clockProvider`, dépôts, `monthForecastProvider` pour la prévision).
  - `MonthSummary` : `Money spent` (positif), `Money budget`, `int budgetPercent` (arrondi au plus proche), `Money forecast`, `ForecastStatus forecastStatus`, `Money remaining` (budget − dépensé, min 0), `Money perDay` (reste ~/ jours restants aujourd'hui compris, division entière), `List<CategorySpend> topCategories` (4 max, dépensé décroissant), `List<UpcomingPayment> upcoming` (dépenses programmées restantes du mois, par date), `List<Transaction> recent` (6 max, date décroissante ; à date égale, la plus récemment ajoutée d'abord).
  - `enum ForecastStatus { onTrack, tight, overrun }` (onTrack : prévision ≤ 95 % du budget ; tight ≤ 100 % ; overrun sinon). Non testé au-delà de onTrack (aucune donnée démo ne donne les autres).
  - `CategorySpend { Category category; Money spent; int? budgetPercent }` ; `UpcomingPayment { String label; Money amount (négatif) ; DateTime date }`.

### Choix à connaître

- Budget du filtre : la démo n'a pas de budget par compte, donc pour tout filtre (Tous, Courant, Joint) budget = somme des budgets des catégories = 2 450 € (donc anneau Courant 71 %, Joint 13 %). Le spec prévoit le budget du compte s'il est défini : non testé.
- « Soit par jour » = division entière : 40 743 ÷ 4 = 10 185 c (101,85 €) ; Courant 71 773 ÷ 4 = 17 943 c.
- Pourcentages par catégorie arrondis au plus proche : Logement 99, Courses 81, Restaurants 99, Transport 74.
- Pastille du Livret A : le nom court dans `DemoData` est « Livret » (pas « Livret A ») ; les tests attendent « Livret ».
- L'opération ajoutée a le libellé « Restaurants » (nom de la catégorie, comportement de l'écran Ajout) et la même date que « Boulangerie » (27/11) : le test exige qu'elle soit au-dessus (tie-break : ajoutée le plus récemment d'abord).
- Format de la date des échéances : seul le fragment « 30 nov » est exigé ; le badge de pourcentage doit être un `Text` dont le contenu est `83 %` (espace normale ou insécable). Les écrans sont testés sur une surface 800×3200 (pas de défilement requis).
- Libellés attendus par les tests : « Dépensé en novembre », « sur 2 450 € de budget », « Prévision fin de mois », « Dans le budget », « Reste à dépenser », « Soit par jour », « Par catégorie », « Tout voir », « À venir ce mois », « Dernières opérations », badges « Manuel » / « Banque » / « Rapproché », pastilles « Tous les comptes », « Courant », « Joint », « Livret ».

## Green

- Fichiers : `lib/domain/dashboard/month_summary.dart`, `lib/application/dashboard/{account_filter,month_summary,month_data}.dart`, `lib/application/{forecast,entry}.dart`, `lib/domain/money.dart` (option `dropZeroCents`), `lib/data/repositories/drift_transaction_repository.dart` (égalité de date : le plus récent d'abord, via rowid), `lib/ui/screens/dashboard/{home_screen,month_card,summary_sections}.dart`, `lib/ui/shell.dart`, ARB fr/en (+ l10n générés)
- Changement : `summarizeMonth` pur dans le domaine ; `monthSummaryProvider` (réexporté par l'application) et `accountFilterProvider` ; `monthForecastProvider` lit désormais des données « dernières poussées » (`summaryRefreshProvider`, observé par l'Accueil) pour suivre les écritures, avec repli sur une lecture unique du dépôt. Écran Accueil fidèle à la maquette (en-tête, pastilles, carte noire avec anneau, grille pastel, à venir, dernières opérations, padding bas 112).
- Suite : 155 réussis, 2 échoués (baseline 142 intacte ; 7 tests `month_summary` et 6 des 8 tests de l'Accueil passent ; `just lint` propre). E2E non exécuté.
- Questions ouvertes : 2 tests de `home_screen_test.dart` sont contradictoires avec les autres tests, donc non modifiés. (1) « Par catégorie » exige `find.text('Loisirs')` absent alors que les 6 dernières opérations (spec du test summary + 4 badges « Banque ») incluent tx-13 de libellé « Loisirs ». (2) « Joint puis Tous » (et l'E2E) exige un seul « 310,30 € » alors que la prévision Joint vaut exactement le dépensé (31 030 c, imposé par month_summary_test) : deux textes identiques.
- Correction review : `month_data.dart`, `summaryRefreshProvider` et les `latest*Provider` supprimés. `monthForecastProvider` et `monthSummaryProvider` font `ref.watch` des flux `transactionsProvider`, `scheduledPaymentsProvider`, `categoriesProvider` et prennent leur valeur via `valueOrFirst` (entry.dart) : valeur du flux si présente, sinon première valeur du dépôt. Un `.future` seul bloque dans un `ProviderContainer` sans écouteur (les tests `month_forecast`/`month_summary` expirent), d'où le repli. Re-tri retiré de `summarizeMonth` ; commentaire sur `rowid` ; tests ajoutés (`dropZeroCents` fr/en, tri « même date » du dépôt). Suite : 159 verts, `just lint` propre.

## Review

- Verdict : fix first → ship après correction (vérifiée par l'orchestrateur : 159 tests, lint propre)
- Must fix (corrigés) : cache global « dernières données poussées » (`summaryRefreshProvider`) remplacé par les flux Drift de `entry.dart` (`valueOrFirst`) ; `Money.format(dropZeroCents)` et tri « même date » maintenant testés.
- Consider : lecture de tout l'historique puis filtrage en mémoire (acceptable à cette échelle) ; `UpcomingPayment.accountId` ajouté pour l'affichage du compte.
- Tests corrigés par l'orchestrateur : deux assertions contradictoires (« Loisirs » absent alors qu'il est une dernière opération ; « 310,30 € » deux fois pour Joint car dépensé = prévision sans historique).

## Answer

- Accueil de la maquette : en-tête, pastilles de compte, carte noire (dépensé, anneau, prévision et état, reste, par jour), Par catégorie (top 4), À venir ce mois, Dernières opérations avec badge de source.
- `summarizeMonth` pur dans `lib/domain/dashboard/`, `monthSummaryProvider` / `accountFilterProvider` sur les flux Drift ; budget du filtre = somme des budgets des catégories (2 450 €) pour tout filtre (pas de budget par compte dans la démo).
- Vérifié : 159 tests passés (baseline 142), lint propre. E2E écrit, non exécuté (pas de `ninja`).
