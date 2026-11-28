# Lecture de la sauvegarde de l'ancienne app

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: non

Spec: `../spec.md` (Le format, Lecture)

## À faire

- `test/fixtures/legacy/build_sample.py` (bibliothèque standard seulement) : génère `sample.mmbackup`, une sauvegarde synthétique (en-tête de 8 octets `0x08`, zip, `backup_meta`, `MyFinance.db` avec les tables du spec). Elle contient : le compte `main` à titre vide, un livret (`piggy_bank`), un compte inactif sans opération ; des dépenses, des revenus, un virement à `toAmount` null ; une ligne `isRemoved = 1` ; un lien `sync_link` supprimé ; une opération sans catégorie ; une opération en USD ; une catégorie avec `limitAmount` ; un `reminding` de chaque type. Données inventées uniquement.
- Modèle du domaine `LegacyBackup` (`lib/domain/import/`) et lecteur `readLegacyBackup(List<int> bytes)` dans `lib/data/import/` (zip après l'en-tête, contrôle de `backup_meta`, SQLite via un fichier temporaire supprimé ensuite).
- Erreur typée pour un fichier qui n'est pas une sauvegarde (pas de zip, pas de `MyFinance.db`, version inconnue).
- Fonction de détection `detectImportFormat(bytes)` → `xlsx` | `legacyBackup` | `unknown`.

## Critères d'acceptation

- [ ] Sur `sample.mmbackup` : nombres exacts de comptes, catégories, opérations, virements et paiements réguliers ; la ligne supprimée et le lien supprimé sont ignorés.
- [ ] Le compte `main` s'appelle « Principal ».
- [ ] Le virement à `toAmount` null a le même montant des deux côtés.
- [ ] L'opération USD est dans les erreurs, avec sa référence.
- [ ] Le même zip sans en-tête est lu aussi.
- [ ] Un `.xlsx`, un fichier texte, un zip sans base : `detectImportFormat` répond juste ; `readLegacyBackup` lève l'erreur typée.
- [ ] Aucun fichier temporaire ne reste après lecture, même en erreur.
