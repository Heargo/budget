# Saisie du montant au clavier natif

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Clavier natif)

## À faire

- Écran Ajout : l'affichage du montant devient un `TextField` numérique décimal, même style qu'aujourd'hui (signe et « € » en préfixe / suffixe), focus automatique à l'ouverture d'une nouvelle saisie : le clavier système s'ouvre.
- Saisie via `parseEuroCents` (virgule ou point, deux décimales au plus) ; montant invalide ou nul → Enregistrer refuse avec le message existant.
- Retirer `AmountKeypad` (et `AmountKey` / la logique de pavé devenue inutile dans `amount_input_logic.dart`). Le bouton Enregistrer reste accessible quand le clavier est ouvert (écran qui se redimensionne, pas masqué).
- Opération `bank` / `matched` : champ en lecture seule, pas de focus. Édition d'une saisie manuelle : champ prérempli, pas de focus auto.
- Mettre à jour les tests widget et E2E qui tapent sur le pavé (`edit_transaction_test.dart`, `add_expense_test.dart`, `repeat_test.dart`…) pour saisir au champ (`enterText`).

## Critères d'acceptation

- [ ] Ouvrir Ajout : le champ montant a le focus.
- [ ] Saisir « 12,5 » puis Enregistrer crée une dépense de −12,50 € ; « 12.50 » donne la même chose.
- [ ] « abc » ou « 0 » : rien n'est enregistré, message affiché.
- [ ] Opération rapprochée : le champ n'est pas modifiable.
- [ ] Plus aucune touche de pavé à l'écran.
- [ ] E2E : ajouter « Boulangerie » 4,20 € au clavier.
