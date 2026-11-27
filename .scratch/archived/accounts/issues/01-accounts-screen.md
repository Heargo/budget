# Écran Comptes et gestion des comptes

Status: resolved
Type: task
Blocked by: F02, M01
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [ ] Avec `DemoData` : « Total sur 3 comptes » = 11 532,72 €.
- [ ] Ajouter un compte « Livret jeune », solde 500 € → il apparaît, total 12 032,72 €, il est proposé dans la feuille Compte de l'écran Ajout.
- [ ] Modifier le solde actuel d'un compte ajuste le solde d'ouverture sans toucher aux transactions.
- [ ] E2E : ajouter un compte et le voir dans la liste.

## Baseline

`just test-summary` (develop, après D01) : 159 passed, 0 failed.

## Seams

- **Cas d'usage `addAccount` / `updateAccount`** dans un `ProviderContainer` sur la base démo : attrape la création (nom, nom court, type, 4 chiffres, couleur, solde actuel → solde d'ouverture) et la modification du solde actuel qui ajuste le solde d'ouverture sans toucher aux transactions ; rate l'UI.
- **Écran Comptes monté par `pumpApp`** : attrape « Mes comptes », « Total sur 3 comptes » = 11 532,72 €, les cartes, le formulaire d'ajout, le compte ajouté visible et proposé dans la feuille Compte de l'écran Ajout, le bouton « Virement » qui ouvre Ajout en mode virement ; rate l'app complète.
- **E2E `integration_test/accounts_test.dart`** : ajouter un compte et le voir dans la liste.

## Red

- Fichiers de test : `test/application/accounts_test.dart`, `test/ui/screens/accounts/accounts_screen_test.dart`, `integration_test/accounts_test.dart`
- Lancer : `flutter test test/application/accounts_test.dart` ; `flutter test test/ui/screens/accounts --plain-name "<début du nom>"` (un test à la fois : après un échec en cours de test, `pumpApp` laisse le process bloqué ~100 s avant de rendre la main) ; E2E : `xvfb-run -a flutter test integration_test/accounts_test.dart -d linux` (non exécutable ici ; `flutter analyze integration_test` ne signale que les symboles à venir)
- API retenue (à créer) :
  - `lib/application/accounts.dart` : `Future<Account> addAccount(Ref ref, {required String name, required String shortName, required AccountKind kind, required String number, required ColorRef colorRef, required Money currentBalance})` (solde d'ouverture = solde actuel, un compte neuf n'a pas de transactions) ; `Future<void> updateAccount(Ref ref, {required String id, name, shortName, kind, number, colorRef, required Money currentBalance})` (solde d'ouverture = solde actuel demandé − somme des transactions du compte ; transactions intactes). Même style que `createCategory(Ref, …)`.
  - UI : onglet « Comptes » (tooltip) → écran avec « Mes comptes », « Total sur N comptes », une carte par compte (nom, `•• <4 chiffres>`, solde), bouton « Virement » (ouvre Ajout en mode virement : « Depuis » / « Vers »), bouton « Ajouter un compte ». Formulaire = `TextField` libellés « Nom », « Nom court », « 4 derniers chiffres », « Solde actuel » ; types par texte « Courant » / « Joint » / « Épargne » ; couleur par tooltip « Couleur N » (palette) ; bouton « Enregistrer ». Modification : appui long sur la carte ouvre le même formulaire prérempli (pas de menu « Modifier »).
- En échec : 10 tests, une ligne chacun :
  - addAccount écrit Livret jeune (solde 500 € → ouverture 50 000) — `accounts.dart` / `addAccount` absents (compilation)
  - addAccount couleur personnalisée stockée en `ColorRef.custom` — idem
  - un compte créé apparaît dans `accountsProvider` avec solde 500 € — idem
  - updateAccount à 1 000 € déplace le solde d'ouverture du même écart, transactions intactes — `updateAccount` absent
  - updateAccount renomme/retype/recolore le compte — idem
  - l'onglet Comptes montre « Mes comptes », « Total sur 3 comptes », 11 532,72 € et 3 cartes — écran provisoire, pas de total
  - « Virement » ouvre Ajout en mode virement — bouton absent
  - ajout de Livret jeune 500 € : listé, total 12 032,72 € sur 4 comptes, écrit en base — bouton « Ajouter un compte » absent
  - le compte ajouté est proposé dans la feuille Compte d'Ajout — bouton « Ajouter un compte » absent
  - appui long sur Livret A, solde 8 000 € : seul le solde d'ouverture change — pas de carte « Livret A »
  - (E2E) `integration_test/accounts_test.dart` : Comptes → Ajouter un compte → Livret jeune 500 € → liste + total 12 032,72 € — « Total sur 3 comptes » absent ; non exécuté, compile (analyze propre)

## Green

- Fichiers : `lib/application/accounts.dart` (addAccount, updateAccount, accountsTotalProvider, selectedAccountProvider), `lib/ui/screens/accounts/{accounts_screen,account_sheet}.dart`, `lib/domain/account_repository.dart` + `lib/data/repositories/drift_account_repository.dart` (`update`), `lib/ui/shell.dart`, `lib/ui/screens/add/add_screen.dart` (`startAsTransfer`), `lib/ui/screens/add/new_category_sheet.dart` (ColorRow, TypeSegment, CustomColorDialog, fieldDecoration rendus publics), ARB fr/en.
- Changement : écran Comptes fidèle à la maquette (retour rond, pilule « Virement », titre, carte noire total + « Synchro OK » statique, cartes pastel avec contour noir si sélectionnée, bouton pointillé) ; formulaire en `BottomSheetScaffold` (ajout, appui long = modification) ; `updateAccount` ajuste le solde d'ouverture de l'écart de solde ; `selectedAccountProvider` (Compte courant par défaut).
- Suite : 169 réussis, 0 échoués (baseline 159 + 10 nouveaux) ; lint propre ; E2E non exécuté ici (compile, analyze propre).
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider : repris dans A03 (parseur/formateur de montants partagés, erreur de saisie au lieu d'un solde à 0, widgets partagés déplacés dans `lib/ui/widgets/`, `updateAccount` atomique avec `getById`, suffixe « € » en dur). `selectedAccountProvider` servira à A02/P03.

## Answer

- Écran Comptes (total, cartes pastel, sélection, « Virement », « Ajouter un compte »), formulaire d'ajout/modification (appui long), `addAccount`/`updateAccount` (le solde d'ouverture absorbe l'écart, transactions intactes), `selectedAccountProvider`.
- Vérifié : 169 tests passés (baseline 159), lint propre. E2E écrit, non exécuté (pas de `ninja`).
