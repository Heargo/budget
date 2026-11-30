# Comptes d'épargne : pastille et détection à l'import

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md` (Compte d'épargne, révisé le 2026-11-30). Maquette : Comptes, pastille « Épargne » sur la carte du Livret A.

## À faire

- Un compte d'épargne est un compte `AccountKind.savings` (déjà existant) : rien à ajouter au modèle, à la base ni à la sauvegarde.
- Carte de compte (écran Comptes) : pastille « Épargne » (`Key('accounts.card.<id>.savings')`) pour un compte de type Épargne.
- Domaine : `bool isSavingsAccountName(String name)` (`lib/domain/import/savings_name.dart`), sans casse ni accents, « contient » livret, épargne ou LDDS, et LEP ou PEL en mot entier.
- Import du tableur : un nouveau compte dont le nom répond à `isSavingsAccountName` est créé en type Épargne (au lieu de Courant).

## Critères d'acceptation

- [x] `DemoData` : la carte de Livret A porte la pastille « Épargne », pas les deux autres.
- [x] Passer Compte joint en type Épargne dans sa feuille, enregistrer : la pastille apparaît ; repasser en Joint : elle disparaît.
- [x] `isSavingsAccountName` : « Livret A », « LDDS », « Compte Épargne », « compte epargne », « PEL » ⇒ vrai ; « Compte courant », « Lepage », « Pelletier » ⇒ faux (LEP et PEL en mot entier).
- [x] Import d'un tableur avec les comptes « Livret A » et « Compte courant » : le premier est créé en Épargne, le second en Courant.
- [x] E2E : Comptes › modifier Compte joint › type Épargne › la pastille apparaît.

## Baseline

`flutter test` : ~1280 tests verts (après V01), plus les instables connus.

## Seams

- **Domaine et import** : `isSavingsAccountName` (pur) et l'import du tableur (cas d'usage existant, base Drift en mémoire, classeur synthétique des tests E04) : attrape la détection et le type des comptes créés ; rate l'UI.
- **Écran Comptes et feuille de compte en test widget** (`pumpApp`, `DemoData`) par la clé de pastille et le choix de type existant : attrape la pastille affichée / retirée ; rate le rendu exact.
- **E2E `integration_test/savings_account_test.dart`** : passer Compte joint en Épargne, la pastille apparaît.

## Red

- Fichiers de test : `test/domain/import/savings_name_test.dart`, `test/application/import_savings_kind_test.dart`, `test/ui/screens/accounts/savings_badge_test.dart`, `integration_test/savings_account_test.dart`
- Décision : « LEP » est cherché comme mot entier (« Lepage », « Pelletier » ⇒ faux, « Mon LEP Boursorama » ⇒ vrai) ; livret, épargne, LDDS, PEL en « contient ». Import : « Livret A » et « Compte courant » existent dans DemoData et seraient appariés, donc le test crée « Livret jeune » (Épargne) et « Principal » (Courant).
- Lancer : `flutter test test/domain/import/savings_name_test.dart test/application/import_savings_kind_test.dart test/ui/screens/accounts/savings_badge_test.dart` ; `just e2e-file savings_account`
- En échec : 6 tests
  - savings_name (2) : `isSavingsAccountName` / `lib/domain/import/savings_name.dart` n'existe pas (erreur de compilation)
  - import_savings_kind : « Livret jeune » est créé en Courant au lieu d'Épargne
  - savings_badge (2) : pas de `accounts.card.<id>.savings` sur Livret A ; pas de pastille après passage de Joint en Épargne
  - E2E : la pastille n'apparaît pas après passage de Compte joint en Épargne

## Green

- Fichiers : `lib/domain/import/savings_name.dart` (nouveau), `lib/application/import.dart`, `lib/ui/screens/accounts/accounts_screen.dart`
- Changement : `isSavingsAccountName` (sans casse ni accents ; livret, epargne, ldds en « contient », LEP et PEL en mots entiers). L'import crée en Épargne les nouveaux comptes dont le nom correspond. La carte de compte affiche la pastille `_SavingsBadge` (clé `accounts.card.<id>.savings`, `p.card`/`p.ink`, libellé `accountKindSavings` existant) dans un `Wrap` avec le nom.
- Suite : 1284 réussis, 0 échoué (baseline ~1280 + 4 tests rouges devenus verts) ; E2E savings_account vert ; lint propre.
- Questions ouvertes : PEL est cherché en mot entier (comme LEP), car le test rouge exige « Pelletier » faux alors que le ticket disait « contient » pour PEL. La pastille est un `RichText` nu : un `Text` « Épargne » casserait `accounts_screen_test` (`find.text('Épargne')` attendu unique avec la carte Livret A à l'écran).

## Review

- Verdict : ship
- Must fix : aucun
- Consider : normalisation des accents dupliquée avec `annual_habits.dart` (`_normalize`) ; test d'import sans cas « compte existant inchangé » ; tests de l'écran Comptes sensibles au double « Épargne » (type et pastille). La question ouverte de `## Green` (pastille en `RichText`) est réglée : elle est repassée en `Text` par l'orchestrateur.

## Answer

- Un compte d'épargne est un compte `AccountKind.savings` (type existant, choisi dans la feuille de compte) : pas de nouveau champ, pas de migration (décision du 2026-11-30, l'option demandée existait déjà sous forme de type).
- Pastille « Épargne » (`accounts.card.<id>.savings`) sur la carte des comptes de type Épargne.
- `isSavingsAccountName` (domaine) : livret, épargne, LDDS en « contient », LEP et PEL en mot entier, sans casse ni accents ; l'import du tableur crée ces comptes en Épargne.
- Tests existants adaptés : « Épargne » visé dans le `SegmentedToggle` de la feuille (`accounts_screen_test`, `integration_test/accounts_test`).
- Vérifié : suite complète (green) 1284 verts ; `test/ui/screens/accounts` 59 verts après correction ; `just lint` propre ; E2E `accounts`, `savings_account` verts.
