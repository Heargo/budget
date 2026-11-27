# Écran Régularisation

Status: ready-for-agent
Type: task
Blocked by: Z02, F02
UI: oui

Spec: `../spec.md`

## À faire

- Écran de la maquette : pastille « N à vérifier » / « Tout est à jour », carte noire (source, dernière synchro, compteurs Rapprochées auto / À vérifier / Règles, bouton « Synchroniser maintenant » avec état en cours), cartes d'items (pastille du type, date · compte, lignes BANQUE / SAISIE, explication, 2 actions ; une fois résolu : coche + texte, carte atténuée en bas), « Règles apprises ».
- Pastille de compteur sur l'onglet Synchro de la barre.

## Critères d'acceptation

- [ ] Avec la démo : 5 items, pastille de barre « 5 ».
- [ ] « Corriger à 54,00 € » résout l'item (texte « Montant corrigé à 54,00 € et lié »), la barre passe à 4, l'opération de l'accueil vaut −54,00 €.
- [ ] « Lier + créer une règle » ajoute la règle à la liste.
- [ ] « Synchroniser maintenant » lance `runSync` (fake) et met à jour « Dernière synchro ».
- [ ] E2E : résoudre les 5 items → « Tout est à jour ».
