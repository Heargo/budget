# Workflow de publication vers le test interne

Status: ready-for-agent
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

- [ ] Un tag différent de la version, ou posé hors de `main`, échoue avant toute lecture de secret (scripts testés en local).
- [ ] Secret absent : échec explicite, jamais un AAB signé en debug.
- [ ] Seul le job de l'environnement `production` lit les secrets ; aucune étape ne les affiche.
- [ ] `actionlint` passe ; toutes les actions sont épinglées par SHA.
- [ ] Le premier envoi réel est vérifié dans O06 : le noter comme non vérifié ici.
