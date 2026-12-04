# Accueil : carte Solde prévu dans le carrousel

Status: ready-for-agent
Type: task
Blocked by: D02
UI: oui

Spec : `../spec.md` (Solde prévu). Maquette : accueil, glisser deux fois.

## À faire

- 3ᵉ carte du carrousel : la courbe de 30 jours de `BalanceForecastCard` (Comptes) en version compacte (courbe moins haute, sans légende ni interrupteur), touchable, tuiles « Dans 30 jours » et « Point bas · <date> », lien « 30 jours · détail » vers l'écran Comptes. Mutualiser la courbe avec la carte des Comptes plutôt que la copier.
- Elle suit le filtre de l'accueil. Filtre Tous : **somme des prévisions de tous les comptes**, jour par jour, avec les échéances de tous les comptes ; à ajouter côté `lib/application/forecast.dart` (prévision d'un ensemble de comptes) et testé sans UI. Un virement entre deux comptes du filtre s'annule dans la somme.
- `includeVariableProvider` (interrupteur des Comptes) s'applique à cette carte.
- La carte des Comptes ne change pas.

## Critères d'acceptation

- [ ] Filtre Compte courant : même point bas et même « Dans 30 jours » que la carte Solde prévu · Compte courant de l'écran Comptes.
- [ ] Filtre Tous : « Dans 30 jours » = somme des « Dans 30 jours » des trois comptes ; un virement Courant → Livret A ne change pas la courbe.
- [ ] Toucher la courbe le 30 nov. ⇒ le solde du jour et « Assurance auto −54,20 € ».
- [ ] « 30 jours · détail » ouvre Comptes.
- [ ] Interrupteur des dépenses variables coupé dans Comptes ⇒ la carte de l'accueil change aussi.
