# Comptes d'épargne : pastille et détection à l'import

Status: claimed
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md` (Compte d'épargne, révisé le 2026-11-30). Maquette : Comptes, pastille « Épargne » sur la carte du Livret A.

## À faire

- Un compte d'épargne est un compte `AccountKind.savings` (déjà existant) : rien à ajouter au modèle, à la base ni à la sauvegarde.
- Carte de compte (écran Comptes) : pastille « Épargne » (`Key('accounts.card.<id>.savings')`) pour un compte de type Épargne.
- Domaine : `bool isSavingsAccountName(String name)` (`lib/domain/import/savings_name.dart`), sans casse ni accents, « contient » livret, épargne, LDDS, LEP ou PEL.
- Import du tableur : un nouveau compte dont le nom répond à `isSavingsAccountName` est créé en type Épargne (au lieu de Courant).

## Critères d'acceptation

- [ ] `DemoData` : la carte de Livret A porte la pastille « Épargne », pas les deux autres.
- [ ] Passer Compte joint en type Épargne dans sa feuille, enregistrer : la pastille apparaît ; repasser en Joint : elle disparaît.
- [ ] `isSavingsAccountName` : « Livret A », « LDDS », « Compte Épargne », « compte epargne », « PEL » ⇒ vrai ; « Compte courant », « Lepage » (mot contenant « lep ») ⇒ à trancher au red : « LEP » est cherché comme mot entier.
- [ ] Import d'un tableur avec les comptes « Livret A » et « Compte courant » : le premier est créé en Épargne, le second en Courant.
- [ ] E2E : Comptes › modifier Compte joint › type Épargne › la pastille apparaît.

## Baseline

`flutter test` : ~1280 tests verts (après V01), plus les instables connus.

## Seams

- **Domaine et import** : `isSavingsAccountName` (pur) et l'import du tableur (cas d'usage existant, base Drift en mémoire, classeur synthétique des tests E04) : attrape la détection et le type des comptes créés ; rate l'UI.
- **Écran Comptes et feuille de compte en test widget** (`pumpApp`, `DemoData`) par la clé de pastille et le choix de type existant : attrape la pastille affichée / retirée ; rate le rendu exact.
- **E2E `integration_test/savings_account_test.dart`** : passer Compte joint en Épargne, la pastille apparaît.

## Red

## Green

## Review

## Answer
