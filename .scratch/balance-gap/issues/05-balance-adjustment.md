# Correction d'écart : avant la période, ajustement de solde et fin

Status: ready-for-agent
Type: task
Blocked by: Q04
UI: oui

Spec : `../spec.md` (Actions : Avant la période, Ajuster le solde, Terminer).

## À faire

- Carte « X € restent inexpliqués » quand la part « avant la période » n'est pas nulle : **Remonter d'un mois** (masqué quand la banque ne fournit plus rien, avec le texte « La banque ne fournit pas d'historique plus ancien ») et **Ajuster de ±X €** (`gap.adjust`, dialogue de confirmation).
- `TransactionSource.adjustment` : migration Drift (valeur de texte, pas de colonne nouvelle), sauvegarde JSON (export / restauration), exclusion des dépenses, revenus, statistiques, prévisions, habitudes annuelles et suggestions de libellés ; comptée dans le solde. Badge « Ajustement » dans Opérations et sur l'accueil.
- Bouton **Terminer · écart expliqué** (`gap.finish`) quand l'écart est expliqué : `finish()` de Q02, retour à Régularisation, la carte Écart de solde est traitée (« Écart expliqué · N saisies en attente à la banque »).

## Critères d'acceptation

- [ ] Démo, novembre : carte « 45,00 € restent inexpliqués » ; Remonter d'un mois ⇒ Decathlon apparaît en manquante, la carte disparaît.
- [ ] Ajuster de −45,00 € ⇒ opération d'ajustement datée d'aujourd'hui, solde −45,00 €, dépenses du mois et statistiques inchangées.
- [ ] Sauvegarde puis restauration : l'ajustement revient avec sa source.
- [ ] Après traitement de toutes les lignes : pastille « Écart expliqué », bouton Terminer ; Terminer ⇒ retour à Régularisation, carte traitée, paires pointées enregistrées en `matched`.
- [ ] E2E : parcours complet de la démo jusqu'à Terminer.
