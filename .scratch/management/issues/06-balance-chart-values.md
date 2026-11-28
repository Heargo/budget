# Solde prévu : chiffres sur la courbe

Status: ready-for-agent
Type: task
Blocked by: G05
UI: oui

Spec: `../spec.md` (Chiffres sur les graphiques)

## À faire

- `balance_forecast_card.dart` (`_Curve`) : axe gauche avec le bas et le haut de la courbe arrondis (`niceTicks` de G05), et 0 en couleur négative s'il est dans l'intervalle ; abscisse « auj. », J+10, J+20, J+30 en dates courtes.
- Point bas marqué d'un point et étiqueté de son montant (`Key('balance.lowLabel')`), en couleur négative s'il est sous 0.
- Toucher la courbe : infobulle date + solde (`Key('balance.tooltip')`), et le libellé de l'échéance du jour s'il y en a une (paiement programmé, virement, habitude).
- Les étiquettes utilisent `formatRounded` (G05) ; les tuiles « Dans 30 jours » et « Point bas » gardent les centimes.

## Critères d'acceptation

- [ ] Compte courant de la démo : l'axe montre le bas et le haut de la courbe, arrondis.
- [ ] Le point bas est étiqueté de son montant arrondi, cohérent avec la tuile « Point bas ».
- [ ] Toucher le jour du loyer montre la date, le solde et « Loyer ».
- [ ] Un compte dont le solde prévu passe sous 0 affiche la graduation 0 et un point bas en couleur négative.
- [ ] Basculer « dépenses variables incluses » recalcule l'axe et le point bas.
