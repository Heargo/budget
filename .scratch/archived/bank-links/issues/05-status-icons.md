# Icônes de statut bancaire dans les listes d'opérations

Status: resolved
Type: task
Blocked by: N01
UI: oui

Spec : `../spec.md` (Statut bancaire d'une opération). Maquette : `?screen=ops` et l'accueil ; ouvrir Carrefour City pour l'écran Modifier. **Suivre la maquette.**

## À faire

- Opérations et Dernières opérations de l'accueil : sous le montant, une icône de 14 px selon `bankStatus` :
  - chaîne grise `#8A8A92` (`Semantics` « Liée à la banque · <libellé bancaire> ») ;
  - horloge grise (« En attente de la banque ») ;
  - chaîne brisée rouge `#B42318` (« Introuvable à la banque »).

  Sans statut, la pastille de source s'affiche comme avant (« Manuel », « Importé », « Ajustement »).
- Opérations : sous la liste, la légende de la maquette : « … À droite : chaîne = liée à la banque, horloge = en attente de la banque (5 jours ou moins), chaîne brisée rouge = introuvable à la banque. »
- Écran Modifier, carte bancaire (Q07) :
  - grand sceau remplacé par la chaîne blanche sur rond noir ;
  - titre « Liée à la banque » au lieu de « Validée par la banque » ;
  - la carte s'affiche pour toute opération qui porte une `bankReference` (et non plus selon la source).
- Les icônes chaîne, horloge, chaîne brisée et cercle-plus vont dans le jeu d'icônes partagé (`category_icons.dart` ou équivalent), pour qu'Associations et Synchro les réutilisent.

## Code à supprimer dans ce ticket

- Le sceau certifié et son tracé, dans `source_badge.dart` et `bank_card.dart`.
- Les cas `bank` / `matched` devenus morts dans le `switch` de `SourceBadge`.
- Les clés l10n « Validée par la banque · … », `sourceBank` / `sourceMatched` si elles ne servent plus.
- Les tests qui figent le sceau (`bank_badge_test.dart`, parties de `bank_link_detail_test.dart`), réécrits vers les icônes.

Une recherche des symboles retirés ne renvoie rien.

## Critères d'acceptation

- [ ] Démo, Opérations :
  - [ ] Carrefour City : chaîne ;
  - [ ] Boulangerie, Le Petit Bistrot, Spotify : horloge ;
  - [ ] Monoprix, Courses drive : chaîne brisée rouge ;
  - [ ] Livret A sans transactions bancaires : aucune icône sur ses opérations antérieures à la couverture.
- [ ] Une opération importée de 2024 n'a pas d'icône et garde « Importé ».
- [ ] Ouvrir Carrefour City ⇒ carte « Liée à la banque » avec la chaîne ; une opération manuelle n'a pas de carte.

## Baseline

`just test-summary` : 02:02 +1582: All tests passed!

## Seams

- **Écrans Opérations et Accueil (Dernières opérations)** en test widget (`pumpApp`, `DemoData`) : par les `Semantics` « Liée à la banque · <libellé> », « En attente de la banque », « Introuvable à la banque » sous les montants, la pastille de source (« Importé », « Manuel », « Ajustement ») des opérations sans statut et la légende sous la liste. Attrape le choix d'icône par `bankStatus` et les exclusions (Livret A, importée 2024) ; rate la couleur et la taille exactes (vérifiées par la capture E2E).
- **Écran Modifier** en test widget (`pumpApp`, `DemoData`) : ouvrir Carrefour City ⇒ carte « Liée à la banque » visible ; une opération manuelle sans `bankReference` n'a pas de carte ; « Validée par la banque » n'apparaît plus. Attrape la condition d'affichage par `bankReference` ; rate le rendu du rond noir.
- **Suite E2E** `integration_test/` existante + capture `just shot` de l'écran Opérations : attrape les régressions du parcours complet et la mise en page des icônes ; rate les cas limites (couverts par les tests widget).

## Red

- Fichiers de test : `test/ui/screens/operations/bank_badge_test.dart` (réécrit), `test/helpers/bank_status_finders.dart` (nouveau), `test/ui/screens/operations/operations_screen_test.dart`, `test/ui/screens/dashboard/home_screen_test.dart`, `test/ui/screens/add/bank_link_detail_test.dart`, `integration_test/bank_link_detail_test.dart` (modifiés)
- Lancer : `timeout 120 flutter test test/ui/screens/operations/bank_badge_test.dart test/ui/screens/operations/operations_screen_test.dart test/ui/screens/dashboard/home_screen_test.dart test/ui/screens/add/bank_link_detail_test.dart` ; E2E : `just e2e-file bank_link_detail`
- En échec : 7 (bank_badge) + 2 (operations_screen) + 1 (home) + 6 (bank_link_detail) tests + 1 E2E
  - bank_badge : Carrefour chaîne / Boulangerie-Bistrot-Spotify horloge / Monoprix-Courses drive chaîne brisée / Livret A sans icône (contraste avec l'horloge de Boulangerie) / importée non liée sans icône (contraste manuelle introuvable) / légende / Accueil 3 chaînes + 3 horloges — aucune `Semantics` de statut, pas de légende (l'UI montre encore sceau ou pastille)
  - operations_screen : « a row shows… » (Semantics « Liée à la banque · CB CARREFOUR CITY 25/11 » absente), Carrefour banner (titre « Liée à la banque » absent)
  - home_screen : Dernières opérations — « Manuel » toujours affiché au lieu de l'horloge
  - bank_link_detail (widget) : Carrefour, Navigo, carte sans `bankReference` pour une opération `bank` (Auchan), carte sans sceau, carte sans transaction bancaire, anglais (« Validated by the bank » encore affiché) — titre et condition d'affichage
  - E2E bank_link_detail : titre « Liée à la banque » absent
- Notes pour green : le démo actuel ne donne pas les statuts du ticket à Monoprix (importée non liée, exclue) ni à Courses drive (avant la couverture du joint, qui commence le 22 nov) ; le seed devra être ajusté pour que Monoprix et Courses drive soient « introuvables ». Le libellé de `Semantics` « Liée… · <libellé> » attendu est le `rawLabel` bancaire (ex. « CB CARREFOUR CITY 25/11 »). Pas de test de l'ancienne légende des sources `bank`/`matched` (pastilles supprimées).

## Green

- Fichiers : `lib/application/bank_links.dart` (`bankStatusLookupProvider`), `lib/ui/widgets/source_badge.dart`, `lib/ui/widgets/category_icons.dart`, `lib/ui/screens/operations/operations_screen.dart`, `lib/ui/screens/dashboard/summary_sections.dart`, `lib/ui/screens/add/add_screen.dart`, `lib/ui/screens/add/bank_card.dart`, `lib/data/demo/demo_data.dart`, `lib/l10n/app_fr.arb`, `app_en.arb`
- Changement : icônes de statut dans `SourceBadge`, légende, carte Modifier selon `bankReference`, sceau et clés l10n retirés. Compte lié = compte ayant des transactions bancaires stockées ; couverture globale (plus ancienne transaction stockée). Seed : seul Monoprix passe en `manual`.
- Suite : 4 fichiers rouges verts ; `just test-summary` +1587 -2 ; lint propre
- Questions ouvertes : tests hors rouge à adapter : demo_bank_history_test (Monoprix attendu `imported`), export_backup_test (export DemoData octet pour octet, Monoprix change de source)

## Answer

- **Construit** : `SourceBadge` affiche sous le montant une icône de 14 px selon `bankStatus` (domaine N01), via `bankStatusLookupProvider` (`lib/application/bank_links.dart`) : chaîne grise `#8A8A92` (« Liée à la banque · <rawLabel> »), horloge grise (« En attente de la banque »), chaîne brisée rouge `#B42318` (« Introuvable à la banque »). Sans statut, la pastille de source reste (« Manuel », « Importé », « Ajustement »). Légende de la maquette sous la liste des Opérations. Carte bancaire de l'écran Modifier : chaîne blanche sur rond noir, titre « Liée à la banque », affichée selon `bankReference` (et non la source). Icônes partagées chaîne, horloge, chaîne brisée, cercle-plus dans `category_icons.dart`.
- **Supprimé** : le sceau et son tracé (`source_badge.dart`, `bank_card.dart`), les cas `bank`/`matched` du switch, les clés l10n `seal*`, `sourceBank`, `sourceMatched`, `bankValidatedBanner` (→ `bankLinkedTitle`). Les tests du sceau sont réécrits vers les icônes.
- **Décisions** (ticket et spec se contredisaient) :
  - Monoprix (tx-18) passe de `imported` à `manual` dans `DemoData` : une importée non liée n'a jamais de statut (règle de domaine inchangée), or le ticket la veut « Introuvable » comme la maquette. `demo_bank_history_test` et la fixture `v1.json` sont alignés.
  - La couverture devient **globale** (plus ancienne transaction bancaire stockée, tous comptes liés) au lieu de « par compte » : sinon Courses drive (joint, 17 nov.) est antérieure à la première ligne bancaire du joint (22 nov.) et reste sans statut. L'essai « par compte + ligne bancaire ajoutée au joint » cassait 17 tests et éloignait la démo des 14 lignes de la maquette. `spec.md` est aligné. Un compte sans transaction bancaire stockée (Livret A) n'est pas lié ⇒ aucun statut.
- **Vérifié** : `just test-summary` 01:53 +1589 All tests passed (baseline +1582) ; `just lint` propre ; `just e2e-summary` 07:34 +63 All tests passed ; review `ship`. Captures Accueil, Opérations, Modifier (Carrefour City) prises par un test E2E temporaire (`just shot` n'écrit aucun fichier : aucun test ne lit `SHOTS`) et comparées à la maquette.
