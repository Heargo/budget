# Compte joint : indiquer qui fait l'opération

Status: ready-for-agent
Type: task
Blocked by: Y01
UI: oui

Spec: `../spec.md` › « Qui fait l'opération »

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

- [ ] Activer « Compte joint » sur le compte courant affiche les deux prénoms et l'étiquette « Joint » ; activer « Compte d'épargne » désactive « Compte joint », et inversement.
- [ ] Une dépense saisie sur le compte joint propose « Fait par », « Moi » présélectionné ; sur un compte courant, « Fait par » est absent.
- [ ] Un virement du compte courant vers le compte joint propose « Fait par ».
- [ ] Une dépense enregistrée avec l'autre personne montre son initiale dans Opérations et sur l'accueil ; la rouvrir montre cette personne sélectionnée.
- [ ] Une opération créée depuis la banque affiche « à préciser », sans pastille. Choisir une personne ne demande pas « Modifier quand même ».
- [ ] Renommer une personne change son nom et son initiale partout.
- [ ] Une échéance créée par un paiement programmé fait par l'autre personne porte cette personne.
- [ ] Désactiver puis réactiver le mode retrouve les personnes des opérations.
- [ ] Sauvegarder puis restaurer garde prénoms et personnes ; une sauvegarde antérieure se restaure sans erreur.
- [ ] La migration v13 → v14 garde toutes les données.
- [ ] E2E : activer le mode, saisir une dépense faite par l'autre personne, voir sa pastille dans Opérations.
