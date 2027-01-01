# Retours de review à reprendre

Status: open (2026-11-27)

Les points « Consider » laissés de côté à la clôture des tickets, pour une passe de nettoyage plus tard. Chaque ligne cite le ticket d'origine (archivé sous `.scratch/archived/`). Cocher une ligne quand elle est traitée ou écartée.

## Correction ou robustesse

- [ ] **Z02** Migrations non testées : `test/data/migration_test.dart` couvre v1→v2 et v2→v3 seulement ; manquent v3→v4 (P02, `annual_habits`) et v4→v5 (Z02, tables de synchro). Les règles demandent des migrations testées (tables présentes, lignes conservées).
- [ ] **Z02** `replaceOpenItems` écrit par `insertOnConflictUpdate` : une clé déjà résolue régénérée repasserait `open` et perdrait sa décision. Aujourd'hui l'état sous-jacent l'empêche ; passer à `insertOrIgnore` pour les clés résolues (`lib/data/repositories/drift_bank_sync_repository.dart`).
- [ ] **Z02** `resolveItem` n'a pas de garde sur un item déjà fermé : un double appel `add` / `linkAsTransfer` / `separate` crée des doublons (`lib/application/sync.dart`).
- [ ] **Z02** `linkAndLearn` sur une saisie sans catégorie ne crée pas de règle, sans le signaler.
- [ ] **Z02** Première synchro sur 30 jours : valeur choisie au green, à confirmer.
- [ ] **E04** Ré-import d'un virement dont l'utilisateur a supprimé une seule jambe : la présence de `<id>:out` suffit à le dire « déjà importé », la jambe `:in` n'est pas recréée. Les virements ne sont jamais « déjà saisis » (le spec ne cite que compte, date, montant) : à documenter. Motif de rejet inconnu affiché en anglais brut (`import_spreadsheet_sheet.dart`, repli `return reason`).
- [ ] **E02** Messages d'erreur de restauration : le littéral `'fichier'` passé comme section à `InvalidField` (`backup_codec.dart` ~l. 83) et les noms de section bruts (`accounts`…) s'affichent tels quels dans le message, y compris en anglais. `restoreBackup` (~200 lignes) mêle mapping JSON et orchestration ; le calcul `startDate`/`anchorDate` duplique la règle de `drift_scheduled_payment_repository.dart` ; la liste des providers invalidés est explicite (fragile si on en ajoute).
- [ ] **E01** Erreur d'enregistrement (`PlatformException`, écriture) non attrapée : la feuille d'export (`export_backup_sheet.dart`) n'a ni `try` ni message d'erreur.
- [ ] **E01** `settings` et `syncState` sont exportés en entier, sans liste blanche : un futur secret rangé par erreur dans `settings` partirait dans la sauvegarde. Liste blanche ou test sur les clés (`lib/application/backup.dart`).
- [ ] **E01** `syncState.lastSync` est écrit sans fuseau (`toIso8601String()` d'une date locale, `drift_bank_sync_repository.dart`) et recopié tel quel ; l'ADR 0007 demande l'ISO 8601 avec fuseau. L'heure est lue deux fois à l'export (`exportedAt`, nom du fichier).
- [ ] **Z03** « Synchroniser maintenant » (`_sync`, `lib/ui/screens/sync/sync_screen.dart`) n'attrape pas les erreurs de `runSync` : aucun message à l'utilisateur. Nécessaire avant le vrai client bancaire (B04).
- [ ] **Z03** `_resolve` fait `ref.read` après un `await` sans `if (!mounted) return;` : peut lever si on change d'onglet pendant la résolution.
- [ ] **Z03** Le compteur « Rapprochées auto » compte toutes les opérations `matched` de la base, pas celles de la dernière synchro ; les cartes résolues (`resolvedItemsProvider`) s'accumulent jusqu'au redémarrage.
- [ ] **Z03** `LastSyncNotifier.markSynced` duplique la date déjà persistée : `ref.invalidate(lastSyncProvider)` suffirait. Les entrées ARB `statsSeason*` ont été reformatées hors périmètre.

- [ ] **S04** `updateTransaction` sur une opération `bank`/`matched` ne verrouille que montant et date : `accountId`, `source`, `transferId`, `bankReference` restent modifiables par un appelant. Repartir de `existing.copyWith(categoryId, label)` ou refuser ces changements (`lib/application/entry.dart`).
- [ ] **S04** Bouton Supprimer de l'écran Modifier : pas de garde contre le double appui ni de gestion d'erreur (Enregistrer en a une) (`lib/ui/screens/add/add_screen.dart`, `_delete`).
- [ ] **S04** Virement en édition : tant que l'autre mouvement n'est pas chargé, « Vers » retombe sur le premier autre compte ; le message `transferNeedsTwoAccounts` ne s'affiche presque jamais (visuel).
- [ ] **P02** Les clusters d'habitudes annuelles ne traversent pas le 31 déc. / 1er janv. (`lib/domain/forecast/annual_habits.dart`, `detectAnnualHabits`).
- [ ] **R01** Accessibilité : `_RoundButton` de l'accueil (`lib/ui/screens/dashboard/home_screen.dart`) est un `GestureDetector` sans `Semantics(button)`, cible de 44 dp (règle : 48 dp). Passer à `IconButton` ou `InkResponse`.
- [ ] **Z01** Proximité de libellé = simple inclusion de chaînes, sans longueur minimale : une saisie « Pain » correspond à tout libellé banque contenant « PAIN » (`_sameLabel`, `lib/domain/reconciliation/reconciliation.dart`). Ajouter un seuil et un test.
- [ ] **Z01** Suppression des accents par une `Map` de 16 majuscules (`_accents`) : fragile pour `Œ`, `Ñ`… Envisager une normalisation Unicode.
- [ ] **E03** Une feuille n'est reconnue que par son nom et l'en-tête `Date et heure` : exiger aussi montant, compte et catégorie, sinon une feuille « Dépenses » mal formée produit une erreur par ligne au lieu d'être ignorée. Les `<t>` phonétiques (`rPh`) des chaînes partagées sont lus avec le texte (`lib/domain/import/spreadsheet_parser.dart`).
- [ ] **T02** Les dépenses d'une catégorie absente de la liste (archivée, supprimée) disparaissent des parts ; comportement non testé (`lib/domain/stats/category_breakdown.dart`).

## Tests manquants

- [ ] **H01** `detectAnnualHabits` tourne deux fois par calcul (dans `classifySpending` et pour les habitudes, `lib/application/forecast.dart`) ; `balanceForecastProvider` mêle `today` et `day` ; le repli `variableIds == null` de `forecastMonth` peut disparaître ; « N autres habitudes » ne se replie plus une fois déplié.

- [ ] **L03** `applyLegacyImport` grossit : extraire l'écriture des paiements (`_importScheduled`). Un paiement dont le compte n'est pas importé est ignoré sans être signalé.

- [ ] **L02** `lib/application/import.dart` : déduplication et création de comptes / catégories en double entre tableur et sauvegarde ; `ImportSession` à deux champs nullables (une `sealed class` serait plus nette) ; `SpreadsheetFormatError('unrecognised file')` pour un fichier non reconnu ; `showImportSpreadsheetSheet` / `settingsImportSpreadsheet` à renommer.

- [ ] **L01** `lib/domain/import/import_format.dart` importe `package:archive` (comme `spreadsheet_parser.dart`) : l'officialiser dans `docs/dev/rules.md` ou déplacer le zip vers `lib/data/`. Le rattrapage d'offsets absolus (`_missingPrefix`) n'est plus testé. Branches d'erreur du lecteur non testées (devise de virement, lien manquant, période inconnue) ; une colonne mal formée lève une erreur non typée. `_read` (~170 lignes) à découper par table.

- [ ] **U07** Constantes de fenêtre publiques alors que seul `reconcile` les lit ; tri des paires de virements par `(k, (out, inn, gap))` peu lisible (`lib/domain/reconciliation/reconciliation.dart`).

- [ ] **U03** Mois passé : `MonthSummary` garde `forecast` / `remaining` / `perDay` factices à côté de `hasForecast: false` (`lib/domain/dashboard/month_summary.dart`) ; un type optionnel serait plus juste. `selectableMonthsProvider` inclut toujours le mois en cours : à documenter. La feuille de mois ne se met pas à jour pendant qu'elle est ouverte.

- [ ] **U02** Non testés : l'édition de la date d'un virement (les deux jambes) et la date initiale du sélecteur. Noms trompeurs `today` / `todayDate` dans `_TopContent` et `late DateTime _date` isolé (`add_screen.dart`).

- [ ] **U01** Le texte du champ montant n'est posé qu'une fois (`didChangeDependencies`, `_shown`) : un changement de langue en cours d'édition garde l'ancien format. `Key('add.save')` n'est utilisée par aucun test. Les tests de montant doivent utiliser les espaces de `intl` (U+202F, U+00A0), pas des espaces ASCII.

- [ ] **U06** Crayon de compte : Tooltip et Semantics portent le même libellé (annonce doublée possible), `editAccountTooltip` lu deux fois (`accounts_screen.dart`) ; le test ne vérifie le solde prérempli que par `isNotEmpty`.

- [ ] **U04** `navBarClearance` (`lib/ui/shell.dart`) répète 68 et 16, la hauteur et la marge de `_NavBar` : en faire des constantes partagées. Le test `bottom_inset_screens_test.dart` ne mesure que les `Text` du premier `Scrollable`.

- [ ] **U05** Pas de test du retour système depuis l'onglet Synchro (même code que Comptes et Statistiques).

- [ ] **P02** Pas de test unitaire du cas `categoryId == null` de `upcomingHabitOccurrences` (habitude groupée par libellé).
- [ ] **T03** L'ordre des habitudes (mois courant d'abord) n'est vérifié nulle part (`lib/application/stats.dart`, `seasonProvider`).
- [ ] **P03** Le test widget de la carte « Solde prévu » sur la démo de base ne vérifie aucune valeur de tuile.
- [ ] **T04** Le test widget de l'onglet Tendance ne vérifie que la présence des barres : ni leur hauteur, ni la part prévue, ni la somme du budget. Une inversion réel/prévu passerait au vert (`test/ui/screens/stats/trend_test.dart`).

## Produit et spec

- [ ] **I01** Zone d'icônes du sélecteur à 120 dp (2 à 3 lignes visibles pour 60 icônes) : à juger sur l'appareil. Un libellé d'icône manquant afficherait l'id brut (`new_category_sheet.dart`, `_ => id`).

- [ ] **S04** Pas de champ libellé dans l'écran Modifier : le libellé est conservé (le cas d'usage sait le changer, le ticket le voulait « modifiable »).
- [ ] **P02** Incohérence du spec : les coefficients de la maquette ont une moyenne de 1,097, irréproductibles avec la définition de l'ADR 0006 (moyenne 1). Ajuster la maquette ou accepter les valeurs de la démo (nov. ≈ 0,97, déc. ≈ 1,22).
- [ ] **R02** Pas de désarchivage : une catégorie archivée reste affichée dans Réglages et rouvre la feuille avec « Archiver » (`lib/ui/screens/settings/settings_screen.dart`). Prévoir « Désarchiver », ou masquer les archivées.
- [ ] **T03** Clé ARB `statsSeasonHabitToggle` ajoutée mais inutilisée : s'en servir comme libellé d'accessibilité du `Switch` d'habitude (`lib/ui/screens/stats/season_tab.dart`), ou la retirer.

## Logique dans l'UI

- [ ] **L02** `import_spreadsheet_sheet.dart` assemble `'$name · ${l10n.importBalanceGap(...)}'` hors ARB : passer le nom en placeholder. (à sortir vers le domaine, testée)

- [ ] **T01** Formatage du pourcentage signé (signe, « – » en dur, « % ») dans `lib/ui/screens/stats/evolution_tab.dart` ; mettre « – » dans l'ARB.
- [ ] **T02** Reste du budget (`budget - spent`) et signe de l'écart calculés dans `lib/ui/screens/stats/categories_tab.dart`.
- [ ] **T03** Tri des habitudes et mois suivant (`% 12 + 1`) dans `seasonProvider`.
- [ ] **T04** Budget mensuel = somme des budgets des catégories de dépense non archivées : règle métier dans `lib/application/stats.dart` (~l. 190), à déplacer dans `lib/domain/stats/` avec un test.
- [ ] **T04** La ligne de budget de l'onglet Tendance est dessinée même quand le budget vaut 0 : la masquer (`lib/ui/screens/stats/trend_tab.dart`).
- [ ] **S04** Signe du montant passé en chaîne `'−'` / `'+'` dans `_displayAmount` (`add_screen.dart`) : enum ou booléen.

## Duplication et lisibilité

- [ ] **T02** Récupération des transactions filtrées (`valueOrFirst` + `filter.matches`) dupliquée entre `evolutionProvider` et `categoryBreakdownProvider` (`lib/application/stats.dart`).
- [ ] **P03** `balanceForecastProvider` recalcule habitudes et coefficients déjà calculés pour `monthForecastProvider` (`lib/application/forecast.dart`).
- [ ] **T01** `current` (dépensé jusqu'à `today`) calculé deux fois dans `lib/domain/stats/spending_comparison.dart`.
- [ ] **T02** `before[rows[i].$1.id]` lu trois fois dans le calcul de l'écart (`category_breakdown.dart`) : variable locale ou `_deltaPercent`.
- [ ] **T03** Initiales de mois via `DateFormat.MMMMd(locale).dateSymbols.NARROWMONTHS` et condition « mois courant ou suivant » dupliquée (`season_tab.dart`).
- [ ] **S04** Deux classes `CategoryGrid` dans des fichiers différents (`lib/ui/screens/dashboard/summary_sections.dart`, `lib/ui/screens/add/category_grid.dart`) : renommer l'une.
- [ ] **P03** `result!` derrière `forecast != null` dans `lib/ui/screens/accounts/balance_forecast_card.dart` : lire via `result`.
- [ ] **T01** `StatsScreen` est un `ConsumerWidget` sans `ref`.
- [ ] **R02** `archiveCategory` et `updateCategory` recopient tous les champs de `Category` : ajouter `Category.copyWith` (`lib/application/categories.dart`). `_create` de la feuille sert aussi à modifier : renommer `_save`.
- [ ] **R02** Le test du refus de changement de type vérifie la SnackBar mais pas son texte.
- [ ] **R01** `settings_screen.dart` : `build` d'environ 160 lignes avec `LayoutBuilder` imbriqué (extraire en-tête et colonnes) ; `Scaffold(backgroundColor)` et `ColoredBox` en double emploi (garder le `ColoredBox` à clé).
- [ ] **R01** `lib/application/settings.dart` : `build` mêle `watch` du flux et `get` ponctuel ; commenter ce double chemin. Commentaire du réchauffage dans `lib/ui/shell.dart` à reformuler sur la vraie raison (éviter un flash « faux » des interrupteurs).

- [ ] **G01** Titre et sous-titre d'un virement (« Courant → Joint ») calculés dans le `build` de `operations_screen.dart` : à sortir en fonction pure. Libellé « Voir tout » au lieu de « Tout voir » (doublon à l'accueil) : à confirmer.
- [ ] **G03** Migration : branche `if (to < 6) DROP COLUMN active` (`lib/data/db/database.dart`) qui ne sert qu'aux tests v1 → v3 ; passer à `stepByStep`. L'édition d'un paiement programmé ne change ni libellé, ni date, ni compte. `AddScreen` cumule trois modes (création, opération, programmé).
- [ ] **G02** `lib/domain/operations/upcoming_count.dart` sans test de domaine dédié (pause, terminé, filtre de compte). Borne haute de date en modification d'un paiement programmé non testée.
- [ ] **G04** Branche `if (to < 7)` de la migration (`lib/data/db/database.dart`) faite pour les tests ; manque un test de migration v4 → v7 avec une ligne `enabled = 0`. Fond de balayage visible pendant le dialogue de confirmation (`confirmDismiss` renvoie false) : à vérifier à l'œil.
- [ ] **G05** `visibleLabels` (`lib/ui/widgets/chart_labels.dart`) sans test unitaire. Corps 9 pt de Saison non adapté à un grand `textScaler`. Contraste `accent` sur carte sombre de Saison non vérifié à l'écran.
- [ ] **G06** `_CurveState.build` (~200 lignes) dans `balance_forecast_card.dart` : extraire axe et infobulle, calcul des bornes en fonction pure testable. Abscisse `[0, 10, 20, 30]` en dur.
- [ ] **G10** Texte d'en-tête de Statistiques calculé dans `build` (`stats_screen.dart`) : fonction pure à extraire. Pas de test de sémantique sur la barre de navigation (`shell.navBar`).
- [ ] **G08** Avec « Accueil ouvert sur = compte par défaut », l'accueil s'affiche brièvement sur « Tous » le temps du chargement des réglages (non testé). Clés `defaultAccountIdKey` / `homeAccountFilterKey` publiques sans lecteur externe. `SelectedAccountNotifier` retombe sur le premier compte (et non plus le premier compte courant) sans réglage.
- [ ] **G09** `setAccountMonthlyBudget` / `setCategoryMonthlyBudget` recopient tous les champs : ajouter `copyWith` à `Account` et `Category`. `summarizeMonth(accounts: const [])` optionnel : un oubli donne en silence le repli sur les catégories, le rendre `required`.
- [ ] **G07** `OperationsFilter.month` hérité (`month ?? DateTime(2000)`) : migrer les appelants vers `period`. Statistiques reçoivent `shownPeriodProvider.start` (janvier pour une année, mois du lundi pour une semaine) : à trancher. Noms de mois fr / en en dur dans `period.dart`. Pas de test de domaine sur une semaine de changement d'heure (la suite tourne en UTC).

- U08 : le choix solde total / solde du compte et son libellé sont calculés dans `HomeScreen.build` ; à déplacer en fonction pure ou provider sous `lib/application/dashboard/`. Couleurs `#66666E` / `#EFEFF2` et « •••• € » en dur dans `month_card.dart`.

- U10 : boucle « 3 mois précédents » dupliquée entre `lib/domain/stats/cumulative_series.dart` et `spending_comparison.dart` (extraire un helper) ; `EvolutionTab.build` > 200 lignes (extraire `_DailyBars`, clé `stats.dayBar.<date>` calculée 3 fois) ; `ChartLegend` à grand facteur de police : tester libellé tronqué et valeur.

- U11 : aucun test ne garde la ligne budget ni la hachure de Tendance dans la zone visible (deux régressions trouvées en capture seulement) ; ajouter un test de position (`stats.trend.budgetLine` dans le rectangle de la carte) et une clé sur la part hachurée avec taille non nulle. `ChartLegend` : pas de test de non-troncature à 360 dp pour un libellé long.

- U12 : `niceTicks` (onglet Évolution, depuis 0, multiples 1/1,5/3) et `axisTicks` (Solde prévu, étendue bas–haut, 1/2/5 × 10^n) coexistent ; unifier si possible. Le test « legend is read as a list » du solde prévu ne vérifie que 2 des 4 entrées.

- U13 : en-tête de Synchro, la tuile « Rapprochées auto » passe sur deux lignes à 360–400 dp et devient plus haute que ses voisines (chiffre décalé) ; aligner les trois tuiles (même hauteur, chiffre en haut) ou raccourcir le libellé.

- U13 : motif « Container blanc rayon 28 + DefaultTextStyle ink » dupliqué dans `accounts_screen.dart` et `budget_screen.dart` ; utiliser `PastelCard(color: p.card)`.

- U09 : un glissement commencé sur un toast fait aussi défiler le contenu dessous (fond non captant, `Listener` translucide) ; test de live region de `app_toast_test.dart` à simplifier.

- G11 : `reorderAccounts` (`lib/application/accounts.dart`) fige le compte par défaut quand aucun n'est choisi, sans test dédié ; il importe une constante de `data/repositories` depuis l'application : passer par une méthode du dépôt de réglages.
- G11 : Réglages › Catégories affiche maintenant les noms dans une rangée défilante en mode normal ; seul « Réorganiser » en avait besoin.
- G11 : `CategoryRepository.reorder` numérote 0..n par type (les `sortOrder` se chevauchent entre types) : correct car tout filtre par type, à documenter.
- Fix libsecret : `MemorySecretStore` sans test et doublon de `test/helpers/fake_secret_store.dart`.

- B04 : `runSync` (`lib/application/sync.dart`) appelle `fetchBalance` avant de vérifier que le compte lié existe (requête inutile pour un lien orphelin) ; commenter l'ordre « comptes liés d'abord ».
- B04 : `BalanceGapItem` encodé dans `bankId`/`candidateIds` (`drift_bank_sync_repository.dart`) sans test de relecture ni d'aller-retour de sauvegarde ; passer à de vraies colonnes s'il y a un 3e usage.
- B04 : décision « Compris » sur un écart de solde (ajout du green, hors ticket) : l'écart revient à chaque synchro tant qu'il persiste ; à valider côté produit.
- B04 : `EnableBankingSource.fetchTransactions` construit le client même pour un compte non lié.

- B05 : aucun test ne restaure une ancienne sauvegarde contenant `dailySync` (elle passe, mais la clé orpheline reste en base) ; `launch_sync.dart` absorbe toute `Exception` sans trace : un log sobre, sans jeton, aiderait ; une matérialisation qui échoue saute la synchro en silence.

- B06 : deux transactions identiques sans référence (même compte, jour, montant, libellé) fusionnent à la déduplication (limite de la référence de repli) ; un `transaction_amount` absent ou mal formé (champ requis par la doc) fait encore échouer toute la synchro.

- J01 : le filet `maskSensitive` ne voit pas un IBAN en minuscules, un libellé ou un nom de compte ; il reste une seconde barrière derrière les gabarits (rien de tel n'est journalisé aujourd'hui).

- B08 : le certificat généré par l'app a une validité fixe (2020-01-01 → 2120-01-01), faute d'horloge dans la couche data.
- [ ] **C02** `settings_screen.dart` : import de `application/categories.dart` sans `show` ; `_BudgetRow` utilise `onOpenBudget!` au lieu de la valeur locale testée ; pilules à 32 dp (maquette) sous la cible de 48 dp.
- [ ] **C02** `test/application/account_budget_test.dart` (« a backup without monthlyBudgetCents… ») a échoué une fois dans une suite complète, non reproduit : test peut-être instable.
- [ ] **C03** `DemoData` sans budget de compte (la maquette a Courant 2 000 €, Joint 600 €) : l'ajouter change le budget affiché à l'accueil (« sur 2 450 € ») et dans les statistiques ; tests à adapter : `test/data/account_budget_test.dart`, `test/application/account_budget_test.dart`, `home_account_budget_test.dart`, `account_budget_field_test.dart`, stats.
- [ ] **C03** `monthSpent` (`lib/domain/budget/month_spent.dart`) sans test unitaire dédié ; `Colors.white` en dur dans `budget_screen.dart` (jeton `onDanger`) ; `_categoryRow` à 7 paramètres, à extraire en widget.
- [ ] **C04** `sync_screen.dart` : boutons de carte à 44 dp (maquette) sous la cible de 48 dp ; clé `sync.item.gap` sans test ; `fontFamily: 'monospace'` répété 3 fois.
- [ ] **C05** « Décembre prévu » (`nextMonthForecast`) n'inclut ni les habitudes annuelles ni les paiements programmés du mois suivant, alors que la carte Tendance annonce les inclure ; la tuile n'a qu'un format vérifié côté widget. `spentThroughDay(..., 31)` nombre magique (`lib/application/stats.dart`) ; `Padding(EdgeInsets.zero)` inutile et `_Tile` proche des tuiles « vs » (`season_tab.dart`).
- [ ] **C05** `test/application/annual_habits_test.dart` (« the forecast applies the seasonal coefficient of the month ») a échoué une fois dans une suite complète, vert seul : instable.
- [ ] **C04** a été commité avec `no_dark_cards_test` cassé (« Source : banque » retiré) ; corrigé dans le commit de C05.
- [ ] **C06** Accessibilité : le graphique Évolution n'a pas d'action sémantique pour lire un jour avec TalkBack (`onIncrease` / `onDecrease`), et son résumé omet le budget (`evolution_chart.dart`).
- [ ] **C06** Graduations et libellés de jours non vérifiés par test (seulement `tickColor`) ; tracé en tirets dupliqué (`evolution_chart.dart`, `chart_legend.dart`) ; `shouldRepaint` toujours `true` ; ids de série en chaînes avec `!` (`evolution_tab.dart`).
- [ ] **V01** À faire sur le téléphone : `just apk` (Kotlin SAF non compilé ici, `startActivityForResult` déprécié), essai réel, et noter si le sélecteur de dossier propose Google Drive / Proton Drive. Les permissions persistantes d'anciens dossiers ne sont jamais relâchées (limite Android 128). Écriture « wt » : un échec en cours laisse le fichier du jour tronqué (réessayé au lancement suivant). Toast générique « écriture impossible » pour un échec du sélecteur. `AutoBackupSettings` sans `copyWith` (copie répétée 4 fois).
- [ ] **W02** `savings.dart` : branche « virement entre deux comptes d'épargne ignoré » non testée ; une opération datée après aujourd'hui compte dans la période en cours ; le message « historique insuffisant » du spec (moins d'un mois complet) n'est pas implémenté.
- [ ] **W01** Normalisation des accents dupliquée (`savings_name.dart`, `annual_habits.dart`) ; test d'import sans cas « compte existant inchangé ».
- [ ] **T05** Accessibilité : la barre d'onglets des Statistiques n'a pas de conteneur sémantique « liste d'onglets » (chaque onglet est `button` + `selected`) ; ajouter un rôle onglet et le tester (`stats_tab_bar.dart`). Le dégradé de droite reste visible en fin de défilement. Libellés et icônes dans un `Map` reconstruit à chaque `build`, avec des `!` (un `switch` suffit). Libellé et titre du filtre calculés deux fois (`stats_filter.dart`).
- [ ] **T06** `savings_tab.dart` : l'échelle commune des montants recalcule la largeur avec des nombres magiques (`- 16`, `/ 3 - 24`) qui répètent l'espacement et le padding des encadrés ; la hauteur de libellé 26 est en dur et ne suit pas le facteur de texte (libellé coupé avec une police agrandie) ; `TextScaler.linear(user.scale(1) * …)` approxime un scaler non linéaire ; `TextPainter` créé dans `build`.
- [ ] **Q01** `gap_review.dart` : `pointAccount` reste longue (~100 lignes) ; la découper en étapes (confirmées, pointage, reste). Une saisie `matched` dont la référence bancaire est hors de la période est traitée comme libre.
- [ ] **Q02** `gap_review.dart` : `moveToAccount` recopie les champs de `Transaction` à la main (pas de `copyWith` dans le modèle) ; `confirm`/`link` et `reject`/`unlink` sont des alias ; `goBackOneMonth` repasse en `AsyncLoading` (l'écran perd la liste pendant le chargement, `copyWithPrevious` la garderait) ; pas de test de `link` sur une transaction bancaire déjà connue en base.
- [ ] **Q03** `gap_screen.dart` (~840 lignes) : extraire la carte de synthèse et la ligne dans des widgets. L'app de démo ne reproduit pas les chiffres de la maquette du pointage (`DemoData` ≠ harnais `gapHarness`). Tests instables sous charge (suite complète) : `spreadsheet_parser_test` « blank row », `enable_banking_client_test` « another 400 error » (verts seuls).
- [ ] **Q04** `gap_logic.dart` `proposedCategory` repère Divers par des noms en dur (fragile au renommage) ; `learnedCategoryFor` duplique `_ruleFor` sans test domaine direct ; `pickGap` utilise `!` sur deux `GapLine` nullables ; `gap_actions.dart` `_categories` recalcule le type déjà connu de `proposedCategory`.
- [ ] **Q05** Un ajustement est traité comme « fixé par la banque » à la modification (`entry.dart:116`, `add_screen.dart:99` : montant et date verrouillés, message trompeur) ; « Ajustement de solde » peut ressortir dans les suggestions de libellés (`label_suggestions.dart:47`) ; ids `cat-misc` / `cat-other-income` en dur dans `gap_adjust_dialog.dart`.
- [ ] **Q06** `gap_logic.dart` `pickCandidates` : la recherche de paire par ligne est en O(n²) (indexer par id de saisie et par référence) ; le tuple `(l, gap, bool, days)` est lu par `$2/$3/$4`. `gap_review.dart` `_undoLinks` recopie `Transaction` champ par champ. Une saisie validée hors période a une `BankTransaction` reconstituée avec le libellé de la saisie. Une candidate liée hors période n'affiche que « Déjà liée ».
- [ ] **Q07** `source_badge.dart` : le gris `#8A8A92` est en dur (à passer par la palette) ; les cas `bank`/`matched` du `switch` sont morts et `sourceBank`/`sourceMatched` peut-être inutilisés. `bank_card.dart` calcule l'écart en jours dans le widget (à extraire en fonction pure) ; le cas −N j n'est pas testé ; le blocage du montant n'est vérifié que par `readOnly`.
- [ ] **D02** `month_card.dart` : « sur … de budget » est à 12 px, la maquette à 11 ; les textes de la carte passent par `FittedBox` (la police de test déborde à 390 px). `home_balance_first_test` vérifie encore l'absence de `home.balance`, une clé supprimée.
- [ ] **D03** `forecast.dart` `filterBalanceForecastProvider` : avec Tous, un virement entre comptes reste en double dans `events` (−x et +x). Les points sont justes, mais l'infobulle et les pastilles de la courbe montrent deux lignes « Virement ». `parts.first` lève une exception s'il n'y a aucun compte. `_low` est dupliqué entre `forecast_card.dart` et `BalanceForecastCard` (à remonter sur `BalanceForecast`).
- [ ] **N06** `sync_screen_test.dart:190` garde « Compris » dans une assertion négative (le ticket voulait une recherche vide). `balance_gap.dart:14` : `defaultAdjustmentLabel` en français en dur dans la couche application (l'UI passe `gapAdjustLabel`). L'état « Écart corrigé » vit en mémoire de session (`_adjustmentsProvider`) et disparaît au redémarrage. `just shot` ne marche pas sur Linux desktop (`takeScreenshot` sans driver) : réparer la recette ou la retirer du workflow.
- [ ] **N08** `bank_links.dart` `deleteBankTransactionsProvider` : `sync.find(reference)` sans `accountId` (une référence n'est unique que par compte ; même motif que les autres cas d'usage du fichier) ; la sauvegarde pour Annuler (`removed`/`bank`) est redondante. `purge_sheet.dart:248,250` `Colors.white` en dur (token palette « sur danger » à créer). Bloc « ligne de transaction bancaire » dupliqué entre `associate_drawer.dart` et `purge_sheet.dart`.
- [ ] **G12** `scheduled_payment.dart` `dueBetween` repart de k=0 à chaque appel (coût qui croît avec l'ancienneté : partir de `materializedThrough`). `add_screen.dart` `_shiftMessage` / `_shiftHint` : logique de texte dans l'écran, à extraire en fonction pure `*_logic.dart` testée. `occurrence(1) == null` (« une fois ») répété dans `shift.dart`, `add_screen.dart`, `shift_sheet.dart` : getter à exposer. `application/scheduled.dart` (~l.50) : commenter pourquoi `through` vaut `shift.from` s'il est futur.
- [ ] **B09** `bank_help_screen.dart` : `build` d'environ 280 lignes avec des closures locales (extraire `_StepCard`, `_FaqCard`) ; titres, « où » et corps des étapes en listes parallèles indexées à la main (un record `_Step`) ; URL du Control Panel en dur dans l'UI (à mettre à côté de `bankRedirectUrl`).
- [ ] **Y02** `entry.dart` : `accounts:` facultatif, à rendre `required`. `Account` recopié champ par champ (`accounts.dart`, `import.dart`, `joint_people.dart`) : un `Account.copyWith`. `import.dart` : garder `people` à l'ajustement du solde n'est pas testé.
- [ ] **B06** `banking_mapping.dart` : sans `entry_reference`, la référence est `transaction_id`, que la documentation d'Enable Banking dit variable d'une lecture à l'autre : risque de réimporter la même transaction. Utiliser la référence de repli à la place, avec une migration des références déjà stockées.
- [ ] **Y03** Le réglage « Verrouillage biométrique » est caché : aucun écran de verrouillage ne le lit. À construire, puis remettre la ligne dans les réglages (`biometricLockProvider` et `settingsBiometricLock` sont gardés) ; le partage du compte joint ne devra alors écouter qu'une fois l'app déverrouillée.
- [ ] **Y03** Même transaction bancaire liée sur A à une opération ordinaire et sur B à un virement depuis son compte personnel : les deux restent, le compte joint compte la somme deux fois, à corriger à la main. Les réunir demanderait de réécrire le mouvement personnel de B.
- [ ] **B06** `linkBankTransaction` avec `correctAmount` sur un virement dont les deux mouvements sont ici n'en corrige qu'un (+210,00 / −200,00) : défaut antérieur à Y03, constaté par un essai.
- [ ] **O05** Police Poppins non embarquée (`budget_theme.dart`) : l'app et les captures de la fiche affichent la police du système. L'embarquer, puis relancer `just store-shots`.
- [ ] **T07** `people_tab.dart` (~900 lignes) : un fichier par carte ; troisième peintre de hachures après `trend_tab.dart` et `savings_tab.dart` (un widget partagé) ; l'échelle du graphique par mois est calculée dans l'écran (à extraire en fonction pure testée).
