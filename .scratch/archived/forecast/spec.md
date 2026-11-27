# Spec : prévisions (P)

Status: ready-for-agent
Date: 2026-11-27

## But

Les prévisions de l'ADR 0006 : dépenses du mois, saisonnalité et habitudes annuelles, solde prévu des comptes.

## Décisions

- Tout le calcul est dans `lib/domain/forecast/` (pur, `today` en paramètre) ; l'application fournit les données (historique, paiements programmés, réglages).
- « Dépenses variables » = dépenses sans `scheduledPaymentId` et hors virements.
- Moyenne journalière = dépenses variables des 3 mois calendaires précédents / nombre de jours de ces mois.
- Jours restants = du lendemain de `today` à la fin du mois.
- Historique de démo : `DemoData` est complété de 2 ans d'historique déterministe (générateur à graine fixe dans `lib/data/demo/history.dart`) qui reproduit les coefficients de la maquette (janv. 1,12 ; févr. 1,18 ; mars 0,95 ; avr. 0,97 ; mai 0,98 ; juin 1,02 ; juil. 1,22 ; août 1,28 ; sept. 1,08 ; oct. 0,96 ; nov. 1,06 ; déc. 1,34) et les habitudes Black Friday (fin nov., ~120 €), Anniversaire (~14 déc., ~60 €), Cadeaux de Noël (10–20 déc., ~420 €), Soldes d'hiver (mi-janv., ~180 €), Vacances d'hiver (févr., ~650 €, compte joint).
- Les habitudes détectées sont activables une par une (table `annual_habits` : clé, activée) ; activées par défaut.
