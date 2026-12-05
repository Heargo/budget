# Correction d'écart : associer à n'importe quelle opération

Status: resolved
Type: task
Blocked by: Q04
UI: oui

Spec : `../../archived/balance-gap/spec.md` (Actions : Associer…). Ce ticket élargit le mode sélection de Q04. Maquette : `?screen=gap`, Associer… sur une manquante ou sur Kebab (absente), et Pointées › Associer à une autre….

## Problème

En mode « Associer… », `pickCandidates` (`lib/ui/screens/gap/gap_logic.dart`) ne propose que les lignes **libres de la période** : pour une transaction bancaire, les saisies absentes et en attente ; pour une saisie, les transactions manquantes. Impossible d'associer à une saisie déjà appariée ou hors période.

## À faire

- Transaction bancaire choisie ⇒ candidates : **toutes les saisies du compte** (hors ajustements), en plus des absentes et en attente :
  - saisies d'une paire « à confirmer » ou « pointée » ;
  - saisies validées par la banque (`matched`, liées à une autre transaction bancaire) ;
  - saisies hors période (avant le début, sans limite de date).
- Saisie choisie ⇒ symétrique : toutes les transactions bancaires connues du compte (manquantes, appariées, validées, hors période : `sync.known` + historique récupéré).
- Tri : écart de montant, puis les lignes libres avant les liées, puis écart de date. Les 6 premières, puis un bouton « Voir N autres opérations ».
- Pastille à droite de la carte : « Déjà liée » ou « Hors période ». Une candidate liée dit à quoi : « Liée à CB AMAZON PAYMENTS du 15 nov. : ce lien sera défait, la transaction redeviendra manquante. » (ou « Liée à la saisie « Amazon » du 11 nov. : … la saisie redeviendra absente ou en attente. »). Son bouton « Associer ici » est secondaire (contour), celui d'une libre est principal.
- Bandeau : « Toutes les opérations du compte, les plus proches en montant puis en date d'abord. Une opération déjà liée perd son lien. »
- Filtre Pointées : chaque ligne (validée par la banque ou pointée) a **Associer à une autre…**, qui ouvre le mode sélection sur sa saisie.
- Toast après une association qui défait un lien : « … pointée … · ancien lien défait ».
- Associer ici sur une candidate déjà liée : l'ancien lien est défait. L'ancienne saisie perd sa `bankReference` et repasse en source `manual` ; l'ancienne transaction bancaire redevient manquante (ou l'ancienne saisie absente / en attente). Pour une paire non validée, l'ancienne paire est rejetée (`reject`) pour ne pas être refaite au recalcul.
- Le nouveau lien suit la règle existante (`_link` : source `matched`, la saisie prend le montant de la banque, items de Régularisation fermés).

## Critères d'acceptation

- [x] Une transaction manquante propose aussi une saisie d'une paire pointée, une saisie validée par la banque et une saisie du mois précédent.
- [x] Associer ici sur une saisie validée par la banque ⇒ la nouvelle paire est validée, l'ancienne transaction bancaire apparaît en manquante, l'écart est recalculé.
- [x] Une saisie absente propose aussi une transaction bancaire déjà appariée ; l'associer défait l'ancienne paire (l'ancienne saisie devient absente / en attente).
- [x] Jamais deux saisies avec la même `bankReference` après une association.
- [x] Texte de la candidate liée visible avant d'associer.

## Baseline

`flutter test` : +1423 -2. Échecs déjà présents, hors périmètre : `test/architecture_test.dart` (a screen folder imports no other screen folder…) et `test/ui/screens/settings/connect_bank_test.dart` (home alerts 7 days before the end of the access).

## Seams

1. **`GapReviewController` (`lib/application/gap_review.dart`) dans un `ProviderContainer`** (Drift en mémoire, `Clock` fixe, source bancaire simulée) : candidates élargies (saisies appariées, validées, hors période ; transactions appariées et connues), lien défait sur une candidate liée (`bankReference` retirée, source `manual`, paire rejetée), unicité de `bankReference`, écart recalculé. Rate le rendu.
2. **`pickCandidates` et le texte de candidate, fonctions publiques de `lib/ui/screens/gap/gap_logic.dart`** : tri (montant, libres avant liées, date), pastilles « Déjà liée » / « Hors période », texte « Liée à … ». Rate l'écran et les boutons.
3. **Écran Correction d'écart en test widget** (`pumpApp`) : 6 premières candidates + « Voir N autres opérations », bandeau, bouton secondaire sur une liée, « Associer à une autre… » dans Pointées, toast « · ancien lien défait ». Rate le parcours complet (E2E existant).

## Red

- Fichiers de test : `test/application/gap_associate_any_test.dart`, `test/ui/screens/gap/gap_candidates_test.dart`, `test/ui/screens/gap/gap_associate_any_test.dart`, `integration_test/gap_associate_any_test.dart` ; `test/ui/screens/gap/gap_actions_test.dart` modifié (test « candidates are sorted by amount gap » : nouvel ordre `b8, a5, a10, a8, a6, a9, a4` et 6 « Associer ici »).
- Lancer : `timeout 120 flutter test test/application/gap_associate_any_test.dart test/ui/screens/gap/gap_candidates_test.dart test/ui/screens/gap/gap_associate_any_test.dart test/ui/screens/gap/gap_actions_test.dart` ; E2E : `just e2e-file gap_associate_any`
- Symboles supposés (à créer au green) : `GapReviewState.entries` (`List<Transaction>`, toutes les saisies du compte hors ajustements) et `GapReviewState.bank` (`List<BankTransaction>`, `sync.known` + récupérées) ; `pickCandidates(GapReviewState state, GapLine picked)` (toutes les candidates triées, l'écran en montre 6) ; `enum GapPickBadge { none, linked, outOfPeriod }` + `pickBadge(GapReviewState, GapLine)` ; `pickLinkedNote(AppLocalizations l10n, String locale, GapLine candidate) -> String?`. Une candidate liée est un `GapLine` avec `entry` et `bank` renseignés (kind toConfirm/pointed/confirmed), `key` = id de la saisie (côté saisies) ou référence (côté banque). Textes attendus : « Voir N autres opérations », « Déjà liée », « Hors période », « Associer à une autre… », bandeau complet, toast contenant « · ancien lien défait ».
- En échec : 13 tests, un E2E inclus
  - controller (compilation, 2 tests) : `state.entries` / `state.bank` n'existent pas ; les 5 tests `link` sur ligne déjà liée échouent par assertion une fois compilés (le fichier ne compile pas encore) ;
  - `gap_candidates_test.dart` : ne compile pas (`pickCandidates(GapReviewState…)`, `GapPickBadge`, `pickBadge`, `pickLinkedNote` absents) ;
  - widget : manquante › 6 premières + « Voir 7 autres opérations » + bandeau — absents ; candidate liée › « Déjà liée », « Liée à CB SUMUP… », bouton secondaire — absents ; « Hors période » — absent ; Associer ici sur liée › toast « · ancien lien défait » — absent ; Associer ici sur libre — « Voir 7 autres… » absent ; saisie absente › transaction appariée b4 proposée avec pastille — absente ; Pointées › « Associer à une autre… » — absent ;
  - `gap_actions_test` « candidates are sorted by amount gap » — encore 3 candidates libres au lieu des 6 plus proches ;
  - E2E `gap_associate_any_test` — « Voir 7 autres opérations » absent.

## Green

- Fichiers : `lib/application/gap_review.dart`, `lib/ui/screens/gap/{gap_logic,gap_pick,gap_line_card,gap_screen,gap_actions}.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `GapReviewState.entries/bank` (les références validées hors période sont reconstituées depuis la saisie) ; `link` défait les liens existants (saisie voisine remise en `manual` sans `bankReference`, paires rejetées) ; `pickCandidates(state, picked)`, `pickBadge`, `pickLinkedNote` (dates via `Period.label`, sans init intl) ; liste de 6 + « Voir N autres opérations », pastille, note, bouton secondaire, « Associer à une autre… » dans Pointées, toast « · ancien lien défait ». `gap_review.dart` réexporte `bankSyncRepositoryProvider` (requis par `gap_candidates_test`).
- Suite : +1445 -2 (baseline +1423 -2, mêmes 2 échecs hors périmètre) ; E2E `gap_associate_any` vert.
- Questions ouvertes : `just lint` échoue sur 2 `unused_import` de `flutter_riverpod` dans `test/application/gap_associate_any_test.dart` et `test/ui/screens/gap/gap_candidates_test.dart` (fichiers rouges figés, à corriger côté red).

## Answer

En mode « Associer… », les candidates sont désormais toutes les opérations du compte : les saisies hors ajustements, appariées, validées ou hors période, et les transactions bancaires connues ou récupérées. `GapReviewState` expose `entries` et `bank` pour cela. `pickCandidates` trie par écart de montant, puis met les libres avant les liées, puis trie par écart de date. L'écran montre les 6 premières, puis « Voir N autres opérations ».

Chaque candidate porte une pastille « Déjà liée » ou « Hors période ». Une candidate liée affiche une note « Liée à … » et un bouton secondaire. Le bandeau a changé, la ligne Pointées a « Associer à une autre… », et le toast dit « · ancien lien défait ».

`link` défait d'abord les liens existants : la saisie voisine perd sa `bankReference` et repasse en `manual`, et les anciennes paires sont rejetées. Jamais deux saisies n'ont la même `bankReference`.

Décision : une saisie validée hors période dont la transaction bancaire n'est pas connue en reçoit une reconstituée depuis la saisie. Sa note « Liée à » porte donc le libellé de la saisie.

Vérifié : tests du ticket, `flutter test` à +1445 -2 (les deux mêmes échecs que la baseline), `just lint` propre, `just e2e-summary` à +59, tout vert.
