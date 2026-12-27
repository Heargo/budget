# Mise en service : comptes, clés et premier envoi

Status: ready-for-human
Type: task
Blocked by: O04, O05
UI: non

À faire par l'utilisateur : comptes, paiement, mots de passe et clés. L'agent peut guider et vérifier, mais ne saisit aucun secret. La création et la vérification du compte Google peuvent prendre du temps : à lancer sans attendre les autres tickets.

## Étapes

- [ ] Créer le compte développeur Play (frais uniques, vérification d'identité). Regarder quelles informations Google rend publiques.
- [ ] Relire `docs/privacy/index.html`, `docs/terms/index.html` et `store/` (O05), choisir l'adresse de contact publique.
- [ ] Créer la clé d'upload hors du dépôt (procédure O02) et la garder, avec ses mots de passe, dans le gestionnaire de mots de passe.
- [ ] Créer l'app dans la Play Console avec l'identifiant définitif, activer Play App Signing, remplir les formulaires (O05), ajouter nos deux adresses au test interne.
- [ ] GitHub : environnement `production` avec approbation obligatoire, limité aux tags `v*` ; ses secrets ; protection de `main` (PR et CI obligatoires, commit de fusion seulement) et des tags `v*` ; alertes et blocage des secrets poussés.
- [ ] Google Cloud : Workload Identity Federation et compte de service limité à cette app, droit de publier en test interne seulement.
- [ ] `just version` (1.0.0+1), PR `develop` → `main`, `just aab`, premier envoi à la main dans la Play Console.
- [ ] Poser le tag de cette première version, puis **refuser** l'approbation du workflow : elle est déjà envoyée à la main (`docs/dev/release.md`).
- [ ] Version suivante (`+2`) par le workflow, pour vérifier O04 de bout en bout.

## Passer nos deux téléphones à la version Play

Sur **chaque** téléphone, l'ancienne app reste installée jusqu'à la fin.

1. Synchroniser une dernière fois le compte joint, puis exporter une sauvegarde et la copier hors du téléphone.
2. Noter ou exporter ce qu'il faut pour reconnecter la banque (B08).
3. Installer la version Play, restaurer, comparer les soldes et le nombre d'opérations avec l'ancienne app.
4. La page de retour de la banque n'est publiée que depuis `main` : la PR doit être fusionnée avant. Reconnecter la banque, puis associer de nouveau les deux téléphones pour le compte joint. Vérifier le nombre d'opérations réunies.
5. Seulement ensuite, désinstaller l'ancienne app : cela efface aussi les copies de fichiers importés restées dans son cache (O05). Puis retirer `dev.budget.app` de `docs/bank-callback/index.html`.

## Critères d'acceptation

- [ ] Une mise à jour passe par le Play Store sur les deux téléphones, sans perte de données.
- [ ] Le workflow a attendu l'approbation avant d'envoyer.
- [ ] La connexion bancaire et la synchro du compte joint marchent avec la version Play.
