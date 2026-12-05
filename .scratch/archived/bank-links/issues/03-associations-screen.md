# Écran Associations : historique de la banque

Status: resolved
Type: task
Blocked by: N02
UI: oui

Spec : `../spec.md`. Maquette : `?screen=assoc`, et l'entrée depuis `?screen=sync`. **Suivre la maquette au pixel près** : textes, ordre, tailles, couleurs.

## À faire

- Route `AssociationsScreen`. On l'ouvre depuis la carte **Associations** de Synchro, placée sous la carte Open banking :
  - icône chaîne sur fond `a1` ;
  - titre « Associations » ;
  - sous-titre « N transactions bancaires non saisies », ou « Toutes les transactions bancaires sont liées » ;
  - pastille du nombre de non saisies (fond `a3`) et chevron.
- Dans la barre du bas, l'onglet Synchro reste sélectionné sur cet écran.
- En-tête :
  - bouton retour vers Synchro ;
  - pastille « N non saisies » (`a3`), ou « Tout est lié » (`a2`) ;
  - titre « Associations » ;
  - sous-titre « Historique de la banque · dernière synchro <date> ».
- Recherche « Rechercher un libellé bancaire » : cherche dans le libellé bancaire et le libellé de l'opération liée.
- Segment **Toutes / Non saisies / Liées**, puis les pastilles de compte (les mêmes que dans Opérations).
- Ligne de compte : « N transactions · banque » à gauche, « L / N liées » à droite.
- Liste groupée par jour de la banque, le plus récent d'abord. En-tête de jour : la date, et à droite le total des débits. Chaque ligne (même gabarit qu'Opérations) :
  - pastille ronde : icône et couleur de la catégorie de l'opération liée, ou icône banque sur `#EDEDF0` si non saisie ;
  - libellé bancaire brut en police mono ;
  - sous-titre « <compte court> · <libellé de l'opération liée> », ou « <compte court> · non saisie dans l'app » ;
  - montant signé, en vert pour un crédit ;
  - dessous, l'icône chaîne grise, ou l'icône Non saisie orange (`Semantics` « Non saisie dans l'app »).
- État vide : « Toutes les transactions bancaires sont saisies. » (filtre Non saisies), sinon « Aucune transaction ».
- Texte d'aide en bas, celui de la maquette.
- Toucher une ligne ouvre le drawer : coquille vide ici, contenu en N04.
- **Pas de synchro à l'ouverture** ni au changement de filtre.
- FR et EN, montants et dates via `intl`, couleurs par `context.palette`.

## Critères d'acceptation

- [x] Démo : 14 transactions, « 8 / 14 liées », pastille « 6 non saisies » ; CB SNCF CONNECT PARIS en tête d'« Aujourd'hui » avec l'icône Non saisie.
- [x] Filtre Non saisies ⇒ 6 lignes ; Liées ⇒ 8 ; pastille Joint ⇒ seulement les transactions du Compte joint.
- [x] Recherche « carrefour » ⇒ CB CARREFOUR CITY 25/11 (libellé bancaire) ; « salaire » ⇒ VIR SEPA SALAIRE ACME (libellé de l'opération liée).
- [x] Ouvrir l'écran ne déclenche aucun appel à la source bancaire.
- [x] Synchro › carte Associations ouvre l'écran ; retour ⇒ Synchro.
- [x] E2E : Synchro › Associations › filtre Non saisies › la ligne SNCF est là.

## Baseline

`just test-summary` (2026-12-05) : `01:46 +1515: All tests passed!`

## Seams

1. **Provider de `lib/application/`** (vue Associations : lignes groupées par jour, filtre Toutes / Non saisies / Liées, compte, recherche sur libellé bancaire et libellé de l'opération liée, compteurs « L / N liées » et non saisies, date de dernière synchro) dans un `ProviderContainer`, Drift en mémoire, `Clock` fixe, client Enable Banking derrière un `MockClient` qui compte les appels. Attrape : règles de filtre, recherche, regroupement, totaux de débits, tri, compteurs, et qu'aucun appel HTTP ne part à la lecture ni au changement de filtre. Rate : le rendu.
2. **Écrans `AssociationsScreen` et Synchro en test widget** (`pumpApp`, `DemoData`), par les textes et `Semantics` visibles. Attrape : carte Associations de Synchro (titre, sous-titre, pastille) et navigation aller/retour, onglet Synchro sélectionné, en-tête (pastille, titre, sous-titre), ligne de compte, gabarit des lignes (libellé, sous-titre, montant signé, `Semantics` « Non saisie dans l'app »), états vides, texte d'aide, drawer coquille au toucher, FR et EN, critères démo (14 / 8 / 6, SNCF en tête d'Aujourd'hui, filtres, Joint, recherches). Rate : l'app complète et l'intégration réelle des routes.
3. **E2E `integration_test/`** : Synchro › Associations › filtre Non saisies › la ligne CB SNCF CONNECT PARIS est là. Attrape : le parcours sur l'app complète. Rate : le détail des règles.

Validation : chaque comportement du ticket est atteint (règles par 1, rendu et navigation par 2, parcours par 3) ; interfaces publiques uniquement (provider exporté, textes, `Semantics`, `Key` documentée) ; seule frontière mockée : HTTP Enable Banking, plus `Clock` ; base en Drift en mémoire ; 3 seams.

## Red

- Fichiers de test : `test/application/associations_test.dart`, `test/ui/screens/sync/associations_screen_test.dart`, `integration_test/associations_test.dart`
- Lancer : `timeout 120 flutter test test/application/associations_test.dart test/ui/screens/sync/associations_screen_test.dart` ; `just e2e-file associations`
- Contrat inventé (à créer au green) : `lib/application/associations.dart` exporte `AssociationStatus {all, unentered, linked}`, `AssociationsFilter({status, account: AccountFilter, query})` (égalité par valeur), `associationsProvider` (`FutureProvider.family<AssociationsView, AssociationsFilter>`), `AssociationsView {days, shown, total, linked, unentered, unenteredAll, lastSync}`, `AssociationDay {day, debits (Money, somme des débits, ≤ 0), rows: List<BankHistoryItem>}`. `total/linked/unentered` : portée compte, insensibles au segment et à la recherche ; `unenteredAll` : tous comptes.
- Clés : `sync.associations` (carte), `associations.status` (Container décoré, pastille), `associations.search`, `associations.row.<reference>`, `associations.drawer`. Nouveaux textes FR/EN déduits de la maquette (EN : « N unentered », « Search a bank label », All / Unentered / Linked, « N transactions · bank », « L / N linked », « not entered in the app », « Not entered in the app »).
- En échec : 1 fichier ne compile pas (symboles de `associations.dart` manquants, 14 tests) ; 21 tests widget et 1 E2E échouent.
  - application/associations_test.dart (14) — `lib/application/associations.dart` n'existe pas : compilation.
  - Synchro carte Associations (4 tests : titre/sous-titre/pastille, tout lié, position, navigation aller/retour) — clé `sync.associations` absente.
  - AssociationsScreen (17 tests : en-tête, tout lié, démo 14/8, totaux de jour, ligne non saisie, ligne liée, filtres Non saisies/Liées, Joint, recherches, états vides, aide, drawer, zéro appel banque, EN) — écran et carte absents, la navigation du helper échoue.
  - E2E Synchro › Associations › Non saisies › SNCF — carte `sync.associations` absente.

## Green

- Fichiers : `lib/domain/reconciliation/associations.dart`, `lib/application/associations.dart`, `lib/application/bank_links.dart`, `lib/application/navigation.dart`, `lib/ui/screens/associations/associations_screen.dart`, `lib/ui/screens/sync/sync_screen.dart`, `lib/ui/shell.dart`, `lib/ui/theme/palettes.dart`, `lib/l10n/app_{fr,en}.arb` (+ régénérés)
- Changement : filtre/regroupement/compteurs purs dans le domaine (`buildAssociations`, `BankHistoryItem` déplacé du côté domaine et ré-exporté), `associationsProvider` lit l'historique local et la dernière synchro sans appel banque. `AssociationsScreen` vit dans l'onglet Synchro (`associationsOpenProvider`, remplace `SyncScreen` dans le shell pour garder la barre du bas), carte `sync.associations` dans Synchro, drawer coquille, 21 textes FR/EN, couleurs `unentered`/`unenteredCircle`/`iconMuted` ajoutées à la palette.
- Suite : 1549 réussis / 0 échoué (baseline 1515 / 0) ; lint propre ; E2E `associations` vert ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Review

Verdict : ship, sans Must fix. Consider :

- `associations_screen.dart` : l'en-tête de jour masque le total des débits quand il vaut 0 (à confirmer sur la maquette).
- `_lastSyncText` et `_DayHeader` calculent les libellés de date (aujourd'hui, hier) dans l'UI ; un équivalent existe peut-être déjà côté Opérations.
- La ligne imbrique deux ternaires pour trois états de pastille ; une fonction nommée serait plus lisible.
- `associationsOpenProvider` est un booléen d'onglet imbriqué géré à la main dans le shell ; une vraie route sera préférable quand le drawer de N04 arrivera.

## Answer

Construit :

- Domaine `lib/domain/reconciliation/associations.dart` : `buildAssociations`, fonctions pures (filtre Toutes / Non saisies / Liées, compte, recherche sur libellé bancaire et libellé de l'opération liée, regroupement par jour décroissant, total des débits du jour, compteurs). `BankHistoryItem` y passe, ré-exporté par `bank_links.dart`.
- Application `lib/application/associations.dart` : `associationsProvider` (`FutureProvider.family` sur `AssociationsFilter`) lit seulement l'historique local et la date de dernière synchro, aucun appel à la banque.
- UI : `AssociationsScreen` (en-tête, recherche, segment, pastilles de compte, ligne de compte, liste par jour, états vides, aide, drawer coquille), carte Associations dans Synchro sous Open banking. L'écran s'affiche dans l'onglet Synchro via `associationsOpenProvider`, ce qui garde la barre du bas et l'onglet sélectionné ; retour ⇒ Synchro. Textes FR/EN, 3 couleurs ajoutées à la palette.

Vérifié :

- `just test-summary` : 1549 réussis, 0 échec (baseline 1515, 0 échec).
- `just e2e-summary` : `+62: All tests passed!`, dont Synchro › Associations › Non saisies › SNCF.
- `just lint` propre.
- Pas de capture d'écran : aucun test E2E n'utilise encore l'infra `SHOTS`, et `just shot associations` n'a rien produit. La mise en page n'a pas été comparée à la maquette au pixel près.
