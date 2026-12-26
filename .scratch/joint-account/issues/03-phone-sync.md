# Synchro du compte joint entre deux téléphones

Status: ready-for-agent
Type: task
Blocked by: Y02
UI: oui

Spec: `../spec.md` › « Partage entre deux téléphones »

## Ce qu'on reprend de Nook

Dépôt voisin `/home/hugo/dev/nook`, même auteur. À lire d'abord : `docs/protocol.md`, `docs/adr/0004-*.md`, `docs/adr/0032-*.md`.

- `src/packages/nook_link` (TLS épinglé, association, mDNS, trames) : Dart pur, dépend de `basic_utils`, `crypto`, `meta` et `pointycastle`. À **copier** avec ses tests, sans l'envoi de fichiers et de textes : une dépendance vers un dépôt voisin casserait la CI.
- `src/packages/nook_sync_engine` : dépend du store générique de `nook_core`, que Budget n'a pas. On reprend le protocole et la fusion, réécrits sur Drift. Laisser de côté les clés des secrets, les filtres par module et les versions par collection.
- `src/modules/sync/lib/src/business/sync_link.dart` : le lien entre transport et moteur.

## À faire

- **ADR 0008** : synchro du compte joint sur le réseau local (pas de serveur, HLC et journal, fusion par le seul répondeur, code repris de Nook).
- **Domaine** `lib/domain/sharing/` : HLC, enregistrements partagés, fusion à trois versions, désaccords, réunion des historiques, choix de la catégorie, retrait des informations d'un compte non partagé. Fonctions pures.
- **Données** : migration du schéma (journal, bases de fusion, suppressions, association, catégories associées) ; toute écriture sur le compte joint passe au journal dans la même transaction ; transport dans `lib/data/link/`.
- **Application** : associer, réunir, synchroniser (lancement, modification, demande), trancher un désaccord, arrêter. Identifiant déterministe des échéances. Dédoublonnage par référence bancaire. Arrêt du partage à la restauration.
- **UI**, textes fr et en : écran `lib/ui/screens/joint/` et ses feuilles, entrées depuis « Modifier le compte » et Synchro, état sur la carte du compte, verrou des virements dont l'autre compte n'est pas ici.
- **Android** : permission pour la découverte mDNS (`CHANGE_WIFI_MULTICAST_STATE` et verrou multicast). Scan du QR code avec le même outil que l'association de Nook (Google Code Scanner : pas de permission caméra), QR code dessiné avec le paquet `qr`.
- **Docs** : `rules.md` (nouvelles frontières simulées : transport, scanner), `GLOSSARY.md` (Partage, Association, Désaccord ; ne pas confondre avec la **Synchro** bancaire), `docs/privacy/index.html` et README (le compte joint passe d'un téléphone à l'autre, sans serveur).

## À vérifier en premier

- Que la référence bancaire d'une même transaction est identique avec deux accès Enable Banking différents. Si la documentation ne le garantit pas, dédoublonner aussi par date, montant et libellé brut, et le noter dans l'ADR.

## Critères d'acceptation

Deux bases en mémoire reliées par un transport simulé, sauf mention contraire.

- [ ] Une dépense saisie sur A apparaît sur B avec la même date, le même montant, la même personne et la même catégorie ; les deux soldes du compte joint sont égaux.
- [ ] Aucun message envoyé ne contient le nom, l'identifiant, le solde ou une opération d'un compte non partagé, y compris pour un virement au libellé par défaut.
- [ ] Un message reçu qui vise un autre compte ou qui dépasse les bornes est refusé sans rien écrire.
- [ ] À l'association, avec 38 opérations communes, 12 propres à A et 5 propres à B, chaque téléphone finit avec 55 opérations et le résumé donne ces nombres. Deux opérations identiques du même côté restent deux.
- [ ] Libellé changé sur A et catégorie changée sur B : les deux changements sont gardés, sans question.
- [ ] Montant changé des deux côtés : un désaccord sur chaque téléphone, chacun garde sa valeur ; choisir sur l'un règle les deux.
- [ ] Suppression sur A et modification sur B : la question est posée ; suppression seule : l'opération disparaît des deux.
- [ ] La même transaction bancaire importée sur A et B donne une seule opération, et n'est « non saisie » sur aucun des deux.
- [ ] Une échéance du compte joint créée sur les deux téléphones hors ligne donne une seule opération après la synchro.
- [ ] Coupure à chaque étape de l'échange, puis reprise : les deux téléphones finissent identiques, sans doublon ni perte (test par tirages, graine fixe).
- [ ] Un virement depuis un compte non partagé est verrouillé en face, sauf la personne, la catégorie et le libellé.
- [ ] Codes différents à l'association : rien n'est enregistré ni envoyé.
- [ ] Un certificat inconnu est refusé (test sur le vrai transport, en local).
- [ ] Restaurer une sauvegarde arrête le partage, après l'avoir annoncé.
- [ ] E2E : associer un second téléphone simulé, recevoir une opération, trancher un désaccord, arrêter le partage.
- [ ] Essai sur deux vrais téléphones Android, sur le même Wi-Fi : association, saisie, coupure du Wi-Fi puis reprise. À faire par l'utilisateur, noté dans `## Answer`.
