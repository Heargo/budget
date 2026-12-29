# Compte joint : indiquer qui fait l'opération

Status: resolved
Type: task
Blocked by: Y01
UI: oui

Spec: `.scratch/archived/joint-account/spec.md` › « Qui fait l'opération »

## À faire

- Domaine : type `Person { id, name }`, les deux personnes d'un compte joint et l'identifiant de « Moi » ; `personId` optionnel sur `Transaction` et `ScheduledPayment`.
- Base : migration du schéma (v14) avec `personId` sur les opérations et les paiements programmés, et les personnes du compte. Un compte déjà `joint` reçoit deux personnes sans prénom.
- Application : modifier le mode et les prénoms ; la saisie enregistre la personne ; une échéance matérialisée reprend celle du paiement programmé.
- Sauvegarde : personnes et `personId`, écrits seulement s'ils existent (le contrat `v1.json` ne change pas) et relus.
- UI, textes fr et en :
  - `account_sheet.dart` : interrupteur `Key('account.joint')`, prénoms `Key('account.person.me')` et `Key('account.person.other')` ;
  - étiquette « Joint » sur la carte du compte ;
  - `add_screen.dart` : `Key('add.who')`, `Key('add.who.me')`, `Key('add.who.other')`, mention « à préciser » ;
  - pastille sur l'accueil et dans Opérations, avec `Semantics` « Fait par <prénom> ».
- La ligne « Partager avec un autre téléphone » arrive avec Y03 : ne pas l'afficher ici.
- `GLOSSARY.md` : Compte joint, Personne, Fait par.

## Critères d'acceptation

- [x] Activer « Compte joint » sur le compte courant affiche les deux prénoms et l'étiquette « Joint » ; activer « Compte d'épargne » désactive « Compte joint », et inversement.
- [x] Une dépense saisie sur le compte joint propose « Fait par », « Moi » présélectionné ; sur un compte courant, « Fait par » est absent.
- [x] Un virement du compte courant vers le compte joint propose « Fait par ».
- [x] Une dépense enregistrée avec l'autre personne montre son initiale dans Opérations et sur l'accueil ; la rouvrir montre cette personne sélectionnée.
- [x] Une opération créée depuis la banque affiche « à préciser », sans pastille. Choisir une personne ne demande pas « Modifier quand même ».
- [x] Renommer une personne change son nom et son initiale partout.
- [x] Une échéance créée par un paiement programmé fait par l'autre personne porte cette personne.
- [x] Désactiver puis réactiver le mode retrouve les personnes des opérations.
- [x] Sauvegarder puis restaurer garde prénoms et personnes ; une sauvegarde antérieure se restaure sans erreur.
- [x] La migration v13 → v14 garde toutes les données.
- [x] E2E : activer le mode, saisir une dépense faite par l'autre personne, voir sa pastille dans Opérations.

## Baseline

`just test-summary` : 1573 tests, All tests passed!

## Seams

- **Données et sauvegarde** : dépôts Drift en mémoire (comptes, opérations, paiements programmés), test de migration v13 → v14 sur le schéma existant, et `backup_codec.dart` (écrit, relit, `v1.json` inchangé). Attrape la persistance des personnes et de `personId`, et la compatibilité ; rate les règles de saisie et l'écran.
- **Cas d'usage `lib/application/`** dans un `ProviderContainer` (Drift en mémoire, `Clock` fixe) : activer ou désactiver le mode, exclusion avec l'épargne, prénoms (vide : « Moi » ou « L'autre » à l'affichage), personne d'une saisie, d'un virement et d'une échéance matérialisée, personnes conservées après désactivation. Rate le rendu.
- **Écrans** en test widget (`pumpApp`, `DemoData`) : feuille du compte, carte du compte, saisie et modification (y compris liée à la banque), Opérations et accueil, par les `Key` du ticket et `Semantics` ; plus le parcours E2E du ticket. Rate les cas limites de stockage.

## Red

- Fichiers de test : `test/helpers/joint_fixtures.dart`, `test/data/joint_account_test.dart`, `test/data/joint_account_migration_test.dart`, `test/application/joint_account_test.dart`, `test/application/joint_account_backup_test.dart`, `test/ui/screens/accounts/joint_account_test.dart`, `test/ui/screens/add/done_by_test.dart`, `integration_test/done_by_test.dart`
- Lancer : `timeout 120 flutter test test/data/joint_account_test.dart test/data/joint_account_migration_test.dart test/application/joint_account_test.dart test/application/joint_account_backup_test.dart test/ui/screens/accounts/joint_account_test.dart test/ui/screens/add/done_by_test.dart` puis `just e2e-file done_by`
- Contrat supposé par les tests : `lib/domain/model/person.dart` (`const Person({required id, required name})`) ; `Account.people` (liste vide par défaut) et `Account.myPersonId` (`String?`) ; `personId` (`String?`) sur `Transaction`, `ScheduledPayment` et les lignes Drift ; `myName` / `otherName` sur `addAccount` et `updateAccount` ; `personId` sur `addTransaction`, `addTransfer`, `scheduleEntry`, `scheduleRepeat` ; clé JSON `personId` dans la sauvegarde.
- Contrat UI : la pastille est un `Semantics(label: 'Fait par <prénom>')` contenant le `Text` de l'initiale ; le choix sélectionné est exposé par `Semantics(selected:` ou `checked: true)` sur ou sous `add.who.me` / `add.who.other`. Le choix épargne de la feuille peut rester le segment « Épargne » ou devenir l'interrupteur « Compte d'épargne » de la maquette (les tests acceptent les deux ; les tests existants attendent le segment).
- `DemoData` n'a pas de personnes (`v1.json` inchangé) : un compte joint sans personnes doit quand même proposer « Moi » / « L'autre » et enregistrer la personne.
- Green doit générer le schéma v14 (`drift_dev schema dump` puis `schema generate` : `drift_schemas/drift_schema_v14.json`, `test/data/generated_migrations/`), requis par le test de migration.
- En échec : 30 tests, tous à la compilation (symboles ci-dessus absents) ; comportement visé, une ligne chacun :
  - the account repository keeps the two persons and « Moi » — `Person`, `Account.people`, `myPersonId` absents
  - the transaction repository keeps the person of an entry — `Transaction.personId` absent
  - the scheduled payment repository keeps the person — `ScheduledPayment.personId` absent
  - migrates v13 to v14 — `people` / `personId` absents, pas de schéma v14
  - turning the mode on gives the account two distinct persons — `people` absent
  - a new joint account has its two persons — `myName` / `otherName` absents
  - the names are trimmed and renaming keeps the identifiers — `myName` / `otherName` absents
  - turning the mode off, to savings, then on again keeps the persons — `personId` sur la saisie absent
  - changing the monthly budget keeps the persons — `people` absent
  - a transfer records the person on both movements — `addTransfer(personId:)` absent
  - a future entry and a repetition keep the person — `scheduleEntry/scheduleRepeat(personId:)` absents
  - a due occurrence takes the person of its payment — `personId` absent
  - pausing and resuming a payment keeps its person — `personId` absent
  - the export writes personId only where there is one — `personId` absent de la sauvegarde
  - export then restore keeps names, « Moi » and the persons — personnes non sauvegardées
  - a backup from before the persons restores — `personId` absent
  - turning Compte joint on shows the two names, then the Joint label — pas d'interrupteur, de prénoms ni d'étiquette
  - choosing savings turns Compte joint off, and back — pas de prénoms ni d'interrupteur
  - the sheet of a joint account does not offer to share it — pas d'interrupteur `account.joint`
  - Fait par is absent on a current account and offered on the joint one — pas de `add.who`
  - a joint account whose persons have no name offers « Moi » and « L'autre » — pas de `add.who`
  - an expense made by Léa shows her initial — pas de choix ni de pastille
  - a transfer to the joint account offers Fait par — pas de `add.who`
  - a bank operation reads « à préciser » — pas de mention
  - choosing a person on a bank operation asks nothing — pas de choix
  - renaming a person changes the name and the initial — pas de champ prénom ni de pastille
  - with the mode off, neither badge nor Fait par — pas de pastille
  - a future expense made by Léa is programmed with her — pas de choix
  - editing a scheduled payment made by Léa keeps her — pas de choix
  - E2E : Compte courant devient joint, dépense de Léa, pastille — build en échec (symboles absents)

## Green

- Fichiers : `lib/domain/model/{person,joint_people,account,transaction,scheduled_payment}.dart`, `lib/domain/transaction_repository.dart`, `lib/domain/backup/backup_codec.dart`, `lib/data/db/database.dart`, `lib/data/repositories/drift_{account,transaction,scheduled_payment}_repository.dart`, `lib/application/{joint_people,accounts,entry,scheduled,backup,bank_links,import}.dart`, `lib/ui/widgets/done_by.dart`, `lib/ui/screens/{add/add_screen,accounts/account_sheet,accounts/accounts_screen,operations/operations_screen,dashboard/summary_sections}.dart`, `lib/l10n/app_{fr,en}.arb`, `GLOSSARY.md`, `drift_schemas/drift_schema_v14.json`, `test/data/generated_migrations/`
- Changement : schéma v14, « Fait par » à la saisie, pastilles, sauvegarde. Après review : deux interrupteurs « Compte d'épargne » et « Compte joint » à la place du segment ; « Fait par » passe à la ligne quand la place manque ; les cas d'usage de saisie enregistrent les personnes dans la transaction de l'écriture. Tests ajoutés : `joint_account_links_test.dart`, `done_by_layout_test.dart` ; adaptés au nouveau geste : `savings_badge_test.dart`, `accounts_screen_test.dart`, E2E `accounts_test.dart` et `savings_account_test.dart`.
- Suite : 1606 réussis, 0 échoué (baseline 1573) ; `just lint` propre ; `just e2e-file` passe sur `accounts` et `savings_account` (E2E complet non lancé).
- Questions ouvertes : aucune

## Review

- Verdict : fix first
- Must fix :
  - `lib/ui/screens/accounts/account_sheet.dart:200-219` — écart avec la maquette validée : le segment Courant/Joint/Épargne reste à côté de l'interrupteur « Compte joint », soit deux commandes pour le même mode. La maquette a deux interrupteurs, « Compte d'épargne » et « Compte joint », sans segment. Remplacer le segment et adapter les tests existants qui l'attendent (les nouveaux acceptent les deux), ou faire valider l'écart par l'utilisateur.
- Consider :
  - `lib/application/bank_links.dart:100`, `lib/application/import.dart:753` — aucun test ne rougit si `personId` ou `people` disparaît (rapprochement, dissociation, ajustement du solde à l'import) : ajouter un test de liaison et dissociation d'une saisie faite par Léa.
  - `lib/application/accounts.dart:61,104,150`, `import.dart:742` — `Account` reconstruit champ par champ (chirurgie au fusil) : un `Account.copyWith`.
  - `lib/ui/screens/add/add_screen.dart:474` — l'écran décide d'enregistrer les personnes, hors transaction de l'écriture : le faire dans les cas d'usage de saisie (envie de fonctionnalité).
  - `lib/ui/widgets/done_by.dart:176` — les deux choix (130 dp max chacun) sont rigides ; à 320 dp ou en grand texte, « Fait par / à préciser » est écrasé : les rendre `Flexible` ou passer à la ligne.
  - Commit : ajouter les fichiers non suivis (`person.dart`, `joint_people.dart`, `done_by.dart`, `drift_schema_v14.json`, `schema_v14.dart`), pas `graft/`.

Vérifié sans défaut : autres écritures (rapprochement, pause, décalage, import, restauration, réordonnancement), identifiants stables, conservation après désactivation, sémantique des pastilles, sécurité.

## Review (relecture des corrections)

- Verdict : ship
- Must fix : aucun. Les deux interrupteurs suivent la maquette ; les tests existants ne changent que de geste.
- Consider :
  - `lib/application/entry.dart` (`accounts:` facultatif) — les cinq appels de `lib/` (`add_screen.dart`) le passent, et `updateScheduledPayment` le lit lui-même. Un futur appelant pourrait l'oublier sans erreur : les personnes ne seraient pas enregistrées, mais rien ne serait perdu à l'affichage, leurs identifiants étant dérivés du compte. Le rendre `required` (tests à adapter), au plus tard avec Y03, où les identifiants dérivés diffèrent d'un téléphone à l'autre : enregistrer les personnes à l'association.
  - `lib/application/import.dart` — `people` conservé à l'ajustement du solde, toujours sans test.
  - `lib/application/joint_people.dart:6` — `Account` encore reconstruit champ par champ : `Account.copyWith`.
  - Commit : ajouter aussi les fichiers non suivis (`lib/application/joint_people.dart`, `joint_account_links_test.dart`, `done_by_layout_test.dart` et ceux déjà listés), pas `graft/`.

## Answer

- **Construit** : mode « Compte joint » avec deux personnes nommées, « Fait par » à la saisie (dépense, revenu, virement, paiement programmé), pastille sur l'accueil et dans Opérations, étiquette « Joint », schéma v14, sauvegarde et restauration.
- **Décisions** :
  - La feuille du compte a deux interrupteurs exclusifs, « Compte d'épargne » et « Compte joint », comme la maquette ; l'ancien sélecteur Courant/Joint/Épargne est retiré.
  - L'identifiant d'une personne dérive de celui du compte, tant qu'aucune personne n'est enregistrée. Il diffère donc d'un téléphone à l'autre : Y03 doit adopter ceux de l'autre à l'association.
- **Vérifié** : `just test-summary` 1606 tests verts (baseline 1573), `just lint` propre, `just e2e-summary` 64 verts dont `done_by`. Pas de capture d'écran : `just shot` ne marche pas sur Linux desktop (déjà noté).
