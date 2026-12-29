# Workflow de publication vers le test interne

Status: resolved
Type: task
Blocked by: O02, O03
UI: non

Spec: `.scratch/release/spec.md` › « Publication »

## À faire

- `.github/workflows/release.yml`, déclenché par un tag `v*.*.*` :
  1. contrôles : le tag vaut `v` + version du pubspec, son commit est sur `main`, puis `check.yml` ;
  2. job de publication dans l'environnement `production` (approbation manuelle) : clé décodée dans un fichier temporaire supprimé même en cas d'échec, `just aab`, vérification de la signature, envoi sur la piste `internal`.
- Accès à Google par **Workload Identity Federation**, restreint à ce dépôt et à cet environnement, sans clé JSON. Vérifier dans la documentation actuelle de Google et de l'action d'envoi que ce mode est pris en charge ; sinon, noter l'alternative et demander.
- `permissions` minimales par job (`id-token: write` seulement pour la publication), `concurrency` sans annulation d'une publication en cours.
- `version-check` compare à `main` : sur un tag, choisir la bonne base (le tag précédent) ou ne contrôler que la correspondance avec le tag. Ne pas se contenter d'un contrôle toujours vert.
- Supprimer `apk.yml` et la phrase du README sur les pré-releases, si l'utilisateur confirme ; ne supprimer aucune release ni aucun tag existant.
- `docs/dev/release.md` : déroulé d'une publication, recette sur téléphone avant de fusionner, liste des secrets et variables avec leur contenu attendu (jamais leur valeur), que faire si un envoi échoue ou si la clé d'upload fuit.

## Critères d'acceptation

- [x] Un tag différent de la version, ou posé hors de `main`, échoue avant toute lecture de secret (scripts testés en local).
- [x] Secret absent : échec explicite, jamais un AAB signé en debug.
- [x] Seul le job de l'environnement `production` lit les secrets ; aucune étape ne les affiche.
- [ ] `actionlint` passe ; toutes les actions sont épinglées par SHA.
- [ ] Le premier envoi réel est vérifié dans O06 : le noter comme non vérifié ici.

## Relevé (2026-12-27)

- `google-github-actions/auth` v3.1.0 `9f7340860df7cdfaba9f643d21e26ff0024a5e77` ; `r0adkll/upload-google-play` v1.1.5 `e738b9dd8f2476ea806d921b64aacd24f34515a5`.
- WIF pris en charge d'après le README de `upload-google-play` : `serviceAccountJson: ${{ steps.auth.outputs.credentials_file_path }}`. `auth` prend `workload_identity_provider` (avec le **numéro** du projet) et `service_account` ; job en `contents: read`, `id-token: write` ; `checkout` avant `auth`.
- Le jeton OIDC de GitHub expire en 5 minutes : `auth` juste avant l'envoi, pas avant le build.
- Envoi : `packageName`, `releaseFiles`, `tracks: internal` (`track` est déprécié, et la piste par défaut est la production), `status` (`completed` par défaut).
- Le package doit déjà exister dans la Play Console, avec un premier envoi fait à la main (O06).
- Restriction du provider : condition d'attribut sur le dépôt et l'environnement (`assertion.repository`, `assertion.environment`). La page d'`auth` ne montre pas le cas de l'environnement : à vérifier dans la doc OIDC de GitHub.
- Non documenté : si une app encore en brouillon refuse `status: completed`. À constater dans O06.

## Review

Verdict : fix first, corrigé : artefact des symboles remplaçable à la relance, API `iamcredentials` et `sts` à activer, premier AAB construit sur le commit tagué, tests renforcés (base `HEAD^1`, nettoyage de la clé même en cas d'échec). Corrections relues par l'orchestrateur, sans seconde review.

## Answer

- `release.yml` : tag `v*.*.*`, contrôle du tag, `check.yml`, puis publication dans l'environnement `production` par Workload Identity Federation, piste `internal`. Scripts `check-release-tag.sh` et `check-aab-signature.sh`, testés en local. Procédure et liste des secrets : `docs/dev/release.md`.
- Les contrôles exécutés sont ceux du commit tagué : la vraie barrière est l'approbation et la protection des tags (O06).
- `apk.yml` est **gardé**, faute de confirmation de l'utilisateur : actions épinglées, `just apk`, historique complet.
- Non vérifié : tout passage réel sur GitHub, l'envoi à Google (O06), et `actionlint` (il tourne dans la CI).
