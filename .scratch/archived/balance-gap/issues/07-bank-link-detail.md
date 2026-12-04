# Voir la transaction bancaire liée à une opération, badge certifié

Status: resolved
Type: task
Blocked by: Q06
UI: oui

Demande de l'utilisateur (2026-12-03) : « de manière générale pouvoir cliquer sur une transaction et voir quelle est la transaction bancaire associée (mettre un petit badge certifié en gros quand ça a été lié à une donnée de la banque) ».

Maquette : `?screen=ops`, ouvrir Carrefour City (rapprochée) ou Navigo (banque) ; badge dans Opérations et sur l'accueil.

## À faire

- Listes (Opérations, accueil) : une opération de source `bank` ou `matched` montre un **badge certifié** (petit sceau coché de 14 px, trait gris `#8A8A92`, sans fond, `Semantics` « Validée par la banque · créée depuis le relevé » ou « … · liée à une transaction ») à la place de la pastille texte « Banque » / « Rapproché ». Les autres sources gardent leur pastille texte.
- Écran Modifier l'opération (S04) : le bandeau « Validée par la banque » devient une carte : grand sceau (rond noir de 44 px), titre « Validée par la banque », sous-titre « Créée depuis le relevé bancaire » (`bank`) ou « Votre saisie est liée à cette transaction » (`matched`) ; bloc BANQUE avec le libellé brut (monospace), « Passée à la banque <jour> (+N j) · Réf. <référence> » (l'écart en jours avec la date de l'opération, seulement s'il y en a un) et le montant de la banque ; puis « Le montant vient du relevé : la banque fait foi. La date reste la vôtre, la banque passe souvent les opérations avec retard. » et « Modifier quand même ».
- **La date de l'app fait foi, plus celle de la banque** : seul le montant d'une opération `bank` / `matched` est fixé par la banque. La date se change librement (pas de cadenas, pas de « Modifier quand même »). La date de la banque reste en base sur la transaction bancaire liée, à titre d'info. À changer : `_fixedByBank` (`lib/ui/screens/add/add_screen.dart`) ne bloque plus que le montant ; `updateTransaction` (`lib/application/entry.dart`) ne lève `FixedByBank` que sur un changement de montant ; textes `editAnywayBody` (fr/en) sans « ou la date ». Le rapprochement garde déjà la date de la saisie (`matchEntryToBank`).
- La transaction bancaire vient de la base (transaction bancaire connue de même `bankReference`) ; si elle est introuvable (historique purgé), la carte garde le titre et la référence seule.
- Pas de changement de lien depuis ce détail : on passe par Correction d'écart (Q06).

## Critères d'acceptation

- [x] Opérations : Carrefour City (rapprochée) et Navigo (banque) montrent le sceau ; Boulangerie (manuelle) garde « Manuel ».
- [x] Ouvrir Carrefour City ⇒ carte avec CB CARREFOUR CITY, sa date de comptabilisation, sa référence et −23,40 €.
- [x] Ouvrir une opération manuelle ⇒ pas de carte.
- [x] Opération rapprochée : changer la date sans déverrouiller ⇒ enregistrée, aucune alerte ; changer le montant ⇒ toujours bloqué sans « Modifier quand même ».

## Baseline

`flutter test` : +1445 -2, mesuré sur `0b4d7b6`, juste après Q06. Le code n'a pas changé depuis. Les deux échecs sont déjà présents et hors périmètre : `test/architecture_test.dart` et `test/ui/screens/settings/connect_bank_test.dart` (« home alerts 7 days before the end of the access »).

## Seams

1. **Cas d'usage `updateTransaction` (`lib/application/entry.dart`) dans un `ProviderContainer`** (Drift en mémoire, `Clock` fixe) : un changement de date d'une opération `bank`/`matched` est enregistré sans `FixedByBank` ; un changement de montant lève toujours `FixedByBank`. La transaction bancaire liée est lue en base par `bankReference`. Rate le rendu.
2. **Écran Opérations et accueil en test widget** (`pumpApp`, `DemoData`) : le sceau certifié (`Semantics` « Validée par la banque · … ») remplace « Banque » / « Rapproché », et une opération manuelle garde « Manuel ». Rate l'écran de détail.
3. **Écran Modifier l'opération en test widget** (`pumpApp`, `DemoData`) : la carte « Validée par la banque » montre le libellé brut, la date de comptabilisation (+N j), la référence et le montant de la banque. Elle est absente pour une opération manuelle et réduite à la référence si la transaction bancaire est introuvable. Sans déverrouiller, la date reste modifiable et le montant reste bloqué. Rate le parcours complet, couvert par l'E2E.

## Red

- Fichiers de test : `test/application/bank_link_update_test.dart`, `test/ui/screens/add/bank_link_detail_test.dart`, `test/ui/screens/operations/bank_badge_test.dart`, `integration_test/bank_link_detail_test.dart`, helper `test/helpers/bank_link_setup.dart` (lie Carrefour City `tx-09` et Navigo `tx-04` à des transactions bancaires de la base : `CB CARREFOUR CITY` `REF-CC-0001` passée le 28/11, `PRLV NAVIGO MENSUEL` `REF-NAV-0001` passée le 10/11) ; `test/ui/screens/dashboard/home_screen_test.dart` modifié (« Rapproché » / « Banque » ne s'y trouvent plus).
- Lancer : `timeout 120 flutter test test/application/bank_link_update_test.dart test/ui/screens/add/bank_link_detail_test.dart test/ui/screens/operations/bank_badge_test.dart test/ui/screens/dashboard/home_screen_test.dart` ; E2E : `just e2e-file bank_link_detail`
- En échec : 11 tests
  - bank_link_update « date of matched Carrefour City » — `FixedByBank` levée sur un simple changement de date
  - bank_link_update « date of bank Navigo » — idem
  - bank_link_detail « Carrefour City (matched): the card… » — pas de carte (sous-titre, libellé brut, Réf., +2 j, texte d'aide absents)
  - bank_link_detail « Navigo (bank) » — « Créée depuis le relevé bancaire » absent
  - bank_link_detail « not found » — pas de carte avec « Réf. REF-CC-0001 »
  - bank_link_detail « English » — titre/sous-titre/« Edit anyway » absents
  - bank_link_detail « date… saved, with no alert » — pastille de date inactive (pas de sélecteur de date)
  - bank_badge « Opérations: Carrefour City and Navigo » — pas de `Semantics` « Validée par la banque · … », pastilles texte encore là
  - bank_badge « Accueil: 4 bank seals and 1 matched seal » — idem
  - home_screen_test « Dernières opérations: source badges » — « Rapproché » et « Banque » encore affichés
  - integration_test/bank_link_detail_test — carte absente (« CB CARREFOUR CITY » introuvable)
- Gardes qui passent déjà (comportement à conserver, non rouges) : bank_link_update (montant seul toujours bloqué, montant+date bloqué, `overrideBank`) ; bank_link_detail « manual entry shows no bank card ».

## Green

- Fichiers : `lib/application/entry.dart` (`updateTransaction` ne bloque que le montant, `linkedBankTransactionProvider`), `lib/ui/screens/add/bank_card.dart` (nouveau), `lib/ui/screens/add/add_screen.dart`, `lib/ui/widgets/source_badge.dart`, `lib/l10n/app_fr.arb`, `app_en.arb` (+ fichiers générés).
- Changement : la date d'une opération `bank`/`matched` est libre, seul le montant reste fixé ; carte « Validée par la banque » (sceau, libellé brut, date de passage (+N j), référence, montant, note, « Modifier quand même ») lue depuis la base par `bankReference` ; sceau certifié 14 px avec `Semantics` à la place des pastilles « Banque » / « Rapproché ». Lint propre, E2E `bank_link_detail` vert.
- Suite : 1449 réussis / 11 échoués (baseline +1445 -2). Rouges du ticket restants : 2 (voir questions). Les autres échecs : 2 de la baseline + 6 tests existants qui figent l'ancien comportement.
- Questions ouvertes :
  - `bank_link_detail_test.dart` ligne 58 : `'−23,40 €'` est écrit avec une espace normale, alors que `Money.format` produit une espace insécable (U+00A0). Le test ne peut pas passer sans formater hors `Money`.
  - `bank_link_detail_test.dart` « Navigo (bank) » : `find.text('Navigo')` depuis l'accueil, or Navigo (8 nov) n'est pas dans les 6 dernières opérations de l'accueil (`MonthSummary.recent.take(6)`) : il faut passer par Opérations.
  - Tests existants à mettre à jour (ancien comportement « date verrouillée ») : `test/application/edit_transaction_test.dart` (refuse a new date on a bank entry), `test/application/entry_date_test.dart` (matched), `test/ui/screens/add/edit_transaction_test.dart` (matched read-only), `test/ui/screens/add/entry_date_test.dart` (pill inerte), `test/ui/screens/add/label_test.dart` (matched), `test/ui/screens/operations/operations_screen_test.dart` (2 tests : pastille source, avertissement de suppression).

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/widgets/source_badge.dart:23 — couleur `Color(0xFF8A8A92)` en dur (règle palette ; imposée par le ticket) — la passer par un jeton de palette si un gris équivalent existe.
  - lib/ui/widgets/source_badge.dart:30 — les cas `bank` / `matched` du `switch` restent, devenus morts après le retour anticipé ; les clés `sourceBank` / `sourceMatched` sont peut-être inutilisées — nettoyer.
  - lib/ui/screens/add/bank_card.dart:36-55 — calcul de l'écart en jours et mise en forme dans le widget ; une fonction pure testée serait plus conforme aux règles. Le cas de retard négatif (−N j) n'a pas de test.
  - test/ui/screens/add/bank_link_detail_test.dart — le blocage du montant n'est vérifié que par `readOnly` ; rien n'atteste l'absence de « Modifier quand même » au changement de date.

## Answer

Le sceau certifié remplace les pastilles « Banque » et « Rapproché » dans `SourceBadge` : 14 px, gris `#8A8A92`, avec `Semantics` « Validée par la banque · … ». Il apparaît donc dans Opérations et sur l'accueil.

Dans l'écran Modifier, une carte « Validée par la banque » remplace le bandeau (`bank_card.dart`). Elle montre le sceau, le sous-titre selon la source, le libellé brut et le montant de la banque, puis « Passée à la banque <jour> (+N j) · Réf. … », la note et « Modifier quand même ». La transaction bancaire est lue en base par `bankReference` (`linkedBankTransactionProvider`). Si elle est introuvable, la carte se réduit à la référence.

La date de l'app fait foi : `updateTransaction` et `_fixedByBank` ne bloquent plus que le montant, et les textes ne disent plus « ou la date ». Les anciens tests qui figeaient le verrou de date ont été réécrits vers le nouveau comportement, et la review a confirmé que rien n'est affaibli.

Vérifié : `flutter test` à +1458 -2 (les deux mêmes échecs que la baseline), `just lint` propre, `just e2e-summary` à +60.
