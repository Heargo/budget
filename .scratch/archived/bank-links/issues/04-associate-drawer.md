# Drawer d'association : lier automatiquement, choisir, ajouter

Status: resolved
Type: task
Blocked by: N03
UI: oui

Spec : `../spec.md` (Lien ; Liaison automatique ; Ajouter comme nouvelle opération). Maquette : `?screen=assoc`. Cas à rejouer :

- PAYPAL *SPOTIFY : lien automatique ;
- PRLV BASIC FIT : mois précédent ;
- CB LECLERC DRIVE : aucune candidate ;
- CB SUMUP › Choisir › Le Petit Bistrot : avertissement de montant ;
- PRLV NAVIGO : déjà liée ;
- CB SNCF › Ajouter.

**Suivre la maquette** : textes, ordre et états grisés.

## À faire

Feuille du bas (poignée, fond assombri, toucher dehors ferme).

**Vue options** (titre « Transaction bancaire ») :

- Bloc BANQUE (fond `bg`) : libellé brut en mono, « <date> · <nom du compte> · Réf. <référence> », montant.
- Si la transaction est liée, bloc LIÉE (fond `soft`, petite chaîne) : libellé de l'opération, « <date> (<écart : même jour, +N j, −N j>) · <compte> · <montant> », bouton **Délier**.
- **Lier automatiquement** : bouton plein `a2`, rond noir avec étincelle. Sous-titre :
  - « « <libellé> » · <date> (<écart>) · <montant> », avec « · déjà liée ailleurs : l'ancien lien sera défait » si la candidate est liée à une autre transaction ;
  - « Aucune opération du même montant à 3 jours près : choisissez-la dans la liste » (bouton grisé) ;
  - « Déjà liée à l'opération la plus probable » (bouton grisé).
- **Choisir une opération** : contour, icône liste, chevron. Sous-titre « Toutes les opérations de l'app, même celles déjà liées ».
- **Ajouter comme nouvelle opération** : contour, icône plus. Sous-titre « <catégorie> (règle <motif> | proposée | par défaut) · <montant> · <date>, modifiable ensuite ». Grisé avec « Déjà liée : déliez-la pour en faire une nouvelle opération » si la transaction est liée.
- Note en bas : « Automatique : même montant, au plus 3 jours d'écart avant ou après, même sur le mois précédent ; la plus proche en date l'emporte. »

**Vue sélection** (titre « Choisir une opération », bouton retour vers les options) :

- Rappel du bloc BANQUE et recherche « Rechercher une opération » (libellé ou catégorie).
- **Toutes** les opérations locales, tous comptes, liées comprises, groupées par jour, la plus récente d'abord. La liste s'ouvre défilée sur le jour le plus proche de la date de la banque.
- Chaque ligne :
  - icône de catégorie ;
  - libellé ;
  - « <compte court> », plus « · liée à <libellé bancaire> » ou « · liée à cette transaction » ;
  - montant signé ;
  - pastille « même montant » (`a2`) si le montant est identique, et chaîne grise si l'opération est liée.
- Note « Une opération déjà liée perd son ancien lien. Si le montant diffère, vous confirmez la correction avant de lier. »

**Avertissement de montant** : boîte de dialogue au-dessus du drawer.

- Pastille « Écart de montant » et titre « Montants différents ».
- Texte « « <libellé> » vaut <montant app> dans l'app et <montant banque> à la banque (écart <signé>). En liant, l'opération de l'app sera corrigée à <montant banque>. »
- Boutons **Annuler** (ferme, le drawer reste en vue sélection) et **Lier et corriger**.

**Toasts avec Annuler** :

- « « <libellé> » liée », avec « · montant corrigé à <montant> » et/ou « · ancien lien défait » selon le cas ;
- « « <libellé> » déliée de la banque » ;
- « « <libellé> » ajoutée dans <catégorie> et liée ».

Dans tous les cas, le drawer se ferme après l'action.

Le bouton « Annuler » de la boîte de dialogue partagée (`operation_dialogs.dart`) garde son libellé. Sa pastille devient paramétrable (« Écart de montant », « Ajustement de solde », « Liée à la banque »).

## Critères d'acceptation

- [ ] Les six cas de la maquette ci-dessus donnent le même résultat, avec les mêmes textes et toasts.
- [ ] Montant identique ⇒ lien sans boîte de dialogue ; montant différent ⇒ boîte de dialogue, Annuler ne change rien.
- [ ] Toast Annuler ⇒ l'opération retrouve son montant, sa source et son ancien lien.
- [ ] La vue sélection s'ouvre sur le jour le plus proche (Basic Fit ⇒ 31 oct. visible).
- [ ] E2E : CB SUMUP › Choisir une opération › Le Petit Bistrot › Lier et corriger ⇒ la ligne passe en liée, et Le Petit Bistrot vaut −54,00 € dans Opérations.

## Baseline

`just test-summary` (2026-12-05, `0786e2f`) : `01:58 +1549: All tests passed!`

## Seams

1. **Logique pure du drawer** (`lib/ui/screens/associations/associate_drawer_logic.dart`, ou `lib/domain/reconciliation/` si c'est une règle métier), testée directement avec `today` et des données littérales : état de « Lier automatiquement » (candidate retenue via `bestMatch`, « déjà liée ailleurs », aucune candidate, déjà liée à la plus probable), écart de jours (même jour, +N j, −N j), catégorie proposée et sa provenance (règle <motif> | proposée | par défaut), liste de sélection groupée par jour avec « même montant », lien porté (« liée à <libellé> » / « à cette transaction ») et jour le plus proche de la date de la banque. Attrape les règles et les textes calculés ; rate le rendu et la navigation.
2. **Écran Associations en test widget** (`pumpApp`, `DemoData`, `Clock` 2026-11-27) : toucher une ligne ouvre le drawer ; les six cas de la maquette (Spotify, Basic Fit, Leclerc Drive, SumUp › Choisir › Le Petit Bistrot, Navigo, SNCF › Ajouter) par les textes visibles, boîte de dialogue de montant (Annuler / Lier et corriger), toasts et leur Annuler (montant, source, ancien lien restaurés, lus via les providers), fermeture du drawer, vue sélection ouverte sur le 31 oct. pour Basic Fit, pastille paramétrable de `operation_dialogs.dart`. Attrape le parcours utilisateur et les textes ; rate l'app complète et la vraie fenêtre.
3. **E2E** `integration_test/associate_drawer_test.dart` : CB SUMUP › Choisir une opération › Le Petit Bistrot › Lier et corriger ⇒ ligne liée, et Le Petit Bistrot vaut −54,00 € dans Opérations. Attrape le câblage complet (navigation, base, flux Drift) ; rate les cas secondaires.

Frontières mockées : aucune nouvelle (base Drift en mémoire, `Clock` fixe). Les cas d'usage lier/délier/ajouter de N02 (`lib/application/bank_links.dart`) sont réutilisés tels quels, déjà testés.

## Red

- Fichiers de test : `test/ui/screens/associations/associate_drawer_logic_test.dart`, `test/ui/screens/associations/associate_drawer_test.dart`, `integration_test/associate_drawer_test.dart`
- Lancer : `timeout 120 flutter test test/ui/screens/associations/associate_drawer_logic_test.dart test/ui/screens/associations/associate_drawer_test.dart` ; `just e2e-file associate_drawer`
- Symboles attendus (`lib/ui/screens/associations/associate_drawer_logic.dart`) : `autoLink(bank, entries)` → `AutoLink{kind: AutoLinkKind.candidate|none|alreadyLinked, candidate, linkedElsewhere}` ; `dayShift(entryDate, bankDate)` → int (entrée − banque) ; `proposedCategoryFor(bank, rules, categories)` → `ProposedCategory{category, origin: CategoryOrigin.rule|fallback (|guessed «proposée» non testé : aucune source dans le modèle), pattern}` ; `buildPickList(bank:, entries:, bankTransactions:)` → `PickList{days: [PickDay{day, rows: [PickRow{entry, sameAmount, linkedBankLabel, linkedHere}]}], nearestDay}`.
- Conventions de rendu testées : dates « Aujourd'hui » / « Hier » / « 25 nov. » (maquette `dayLabel`), « Réf. <référence stockée> » (ex. `Réf. demo-k2`), écart « même jour » / « −2 j » / « +3 j », drawer repéré par `Key('associations.drawer')`, retour de la vue sélection non testé (pas de clé convenue).
- Pastille paramétrable de `operation_dialogs.dart` : pas d'API existante à viser, testée par le rendu (« Écart de montant » + « Montants différents » + Annuler / Lier et corriger).
- En échec : 3 fichiers, tous rouges
  - logic (11 tests) — `associate_drawer_logic.dart` n'existe pas (erreur de compilation : autoLink, dayShift, proposedCategoryFor, buildPickList).
  - widget (20 tests, tous rouges) — le drawer est un `SizedBox` vide : options, sous-titres, vue sélection, boîte de dialogue, toasts, Annuler, Délier, Ajouter, fermeture, défilement sur le 31 oct. (cas 1 à 6, plus ordre/textes/note, toucher dehors, recherche, lignes avec « liée à … », « même montant »).
  - E2E `associate_drawer_test.dart` — échoue au toucher de « Choisir une opération » (absent du drawer).

## Green

- Fichiers : `lib/ui/screens/associations/associate_drawer_logic.dart`, `associate_drawer.dart`, `lib/ui/screens/associations/associations_screen.dart` (`ListView` paresseux conservé), `lib/ui/widgets/operation_dialogs.dart` (`confirmWithBadge`), `lib/ui/widgets/bottom_sheet_scaffold.dart` (`leading`), `lib/l10n/app_fr.arb`, `app_en.arb` (+ générés).
- Changement : logique pure (autoLink, dayShift, proposedCategoryFor, buildPickList) ; drawer à deux vues (options, sélection défilée sur le jour le plus proche) branché sur les cas d'usage de `bank_links.dart`, boîte de dialogue à pastille paramétrable, toasts avec Annuler.
- Suite : 1582 réussis, 0 échoué (baseline 1549) ; widgets, E2E et lint verts ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Answer

Construit :

- `lib/ui/screens/associations/associate_drawer_logic.dart` : fonctions pures `autoLink` (candidate via `bestMatch`, liée ailleurs, aucune, déjà liée), `dayShift`, `proposedCategoryFor` (règle <motif> ou par défaut) et `buildPickList` (toutes les opérations groupées par jour, « même montant », lien porté, jour le plus proche de la banque).
- `lib/ui/screens/associations/associate_drawer.dart` : drawer à deux vues (options, sélection avec recherche, ouverte sur le jour le plus proche), avertissement de montant, toasts avec Annuler. Il réutilise les cas d'usage de N02 (`bank_links.dart`).
- `operation_dialogs.dart` : pastille de la boîte de dialogue partagée paramétrable (`confirmWithBadge`). `BottomSheetScaffold` : paramètre `leading` pour le retour de la vue sélection. Clés l10n fr et en.

Décisions :

- La provenance « proposée » de la catégorie n'est pas gérée : le modèle n'a aucune source de catégorie devinée hors règle apprise. On affiche donc « règle <motif> » ou « par défaut ».
- La liste de l'écran Associations reste un `ListView` paresseux. Le test widget fait défiler jusqu'à la ligne voulue.
- Les tests attendaient d'abord une espace normale avant « € ». Ils ont été corrigés en U+00A0, comme `Money.format`.

Vérifié :

- 11 tests de logique, 22 tests widget (les six cas de la maquette, dialogue, toasts, Annuler, ouverture sur le 31 oct.) et l'E2E `associate_drawer_test.dart`.
- `just test-summary` donne 1582 réussis, 0 échec (baseline 1549). `just e2e-summary` donne 63 réussis. `just lint` est propre.
- Captures des deux vues à 412×915, relues à 0,5 : mise en page conforme.

Consider (review, non bloquants) :

- `proposedCategoryFor` refait la recherche de règle de `proposedCategory` du domaine. Exposer la règle retenue depuis le domaine éviterait toute divergence. De même, le toast d'ajout pourrait lire la catégorie renvoyée par `addFromBank`.
- La vue sélection n'est pas paresseuse (`SingleChildScrollView` + `ensureVisible`). C'est à revoir pour un historique long.
