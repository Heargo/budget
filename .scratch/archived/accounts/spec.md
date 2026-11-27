# Spec : comptes (A)

Status: ready-for-agent
Date: 2026-11-27

## But

Voir et gérer les comptes et leurs paiements programmés ; la courbe de solde prévu arrive avec P03.

## Décisions

- Écran Comptes : titre « Mes comptes », bouton « Virement » (ouvre Ajout en mode virement), carte noire « Total sur N comptes », cartes de comptes pastel (icône, nom, •• numéro, solde) ; toucher une carte la sélectionne pour les sections du bas.
- Ajouter / modifier un compte : nom, nom court, type (courant, joint, épargne), 4 derniers chiffres, couleur (palette ou personnalisée), solde actuel (le solde d'ouverture est déduit).
- Paiements programmés du compte sélectionné : pastille date (jour + mois de la prochaine échéance), libellé, « <type> · <fréquence> », montant (revenu en vert) ; « + Ajouter un paiement programmé » ouvre Ajout avec Répétition = Chaque mois et ce compte.
- Échéances passées : au lancement (et chaque jour), chaque échéance arrivée crée l'opération correspondante (source manual, `scheduledPaymentId`), une seule fois.
