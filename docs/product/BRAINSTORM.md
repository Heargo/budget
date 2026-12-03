# Cadrage

Status: validé (maquette 2026-11-27, complétée le 2026-11-28 : opérations, paiements programmés, chiffres des graphiques)

## Besoin

Une app Android personnelle pour suivre son budget :

- ajout de dépenses et de revenus par catégorie, et de virements entre comptes ;
- plusieurs comptes (courant, joint, livret…) ;
- tableau de bord principal : **les dépenses du mois** ;
- plusieurs tableaux de bord et graphiques, notamment la **prévision des dépenses du mois** et la **prévision de l'argent sur un compte**, qui tiennent compte des mois précédents, des **mêmes mois des années précédentes** (vacances, anniversaires, soldes…), des factures et paiements réguliers et des virements programmés entre comptes ;
- une UI propre et ergonomique dans l'esprit de la référence (cartes blanches et pastel, gros chiffres, pastilles arrondies), avec une **palette de couleurs facile à changer** ;
- connexion à la banque via l'**API Enable Banking** (offre gratuite) ; secrets de l'API stockés de la façon la plus sûre possible (clé générée dans le Keystore, jamais exportée : ADR 0004) ;
- **import de l'historique** depuis l'export tableur `.xlsx` d'une autre app de budget (dépenses, revenus, transferts), et **sauvegarde / restauration** de toutes les données dans un fichier JSON lisible (ADR 0007) ;
- une **synchro** chaque soir, ou au moins une fois par jour au lancement, qui ajoute les oublis et rectifie les erreurs de saisie manuelle, avec un **écran de régularisation** pour lier et corriger, et qui apprend pour faciliter les synchros suivantes.

## Maquette

Maquette interactive validée : [docs/product/maquette/index.html](maquette/index.html), page autonome à ouvrir dans un navigateur (ou `preview_start maquette`, port 4400) ; `?screen=stats|accts|sync|add|settings`, `?palette=ocean|sunset|sauge` et `?screen=settings&sheet=export|restore|import` ouvrent un écran, une palette ou une feuille. Elle est générée par `scripts/build_maquette.py` depuis le canevas de design https://claude.ai/artifact/Uy7DkY5KM89t3f7wUg4pks (6 écrans : Accueil, Statistiques, Comptes, Régularisation, Ajout, Réglages). Points validés en itération :

- **Accueil** : mois courant, filtre par compte (pastilles), carte blanche (dépensé, anneau % du budget, prévision fin de mois avec la part due aux habitudes annuelles, solde des comptes du filtre, masqué tant qu'on ne le touche pas), 4 catégories principales en cartes pastel, prélèvements à venir, dernières opérations avec badge de source (Manuel, Banque, Rapproché).
- **Ajout** : Dépense / Revenu / Virement, montant au pavé numérique, grille de catégories sur 2 lignes (défilement horizontal au-delà de 8) avec « + Nouvelle », ligne **Compte** (ou **Depuis** / **Vers** pour un virement) qui ouvre une feuille de cartes de comptes, ligne **Répétition** qui ouvre une feuille : une seule fois, chaque semaine, toutes les 2 semaines, chaque mois, trimestre, semestre, année, « tous les X jours/semaines/mois » ; fin jamais, à une date, ou après N fois ; résumé et prochaines dates.
- **Nouvelle catégorie** : dépense ou revenu, nom, 12 icônes, 8 couleurs de la palette ou couleur personnalisée, budget mensuel en saisie libre.
- **Statistiques** : onglets Évolution (cumul du mois, projection, moyenne 3 mois, même mois N-1, budget ; dépenses par jour), Catégories (donut, barres, écart au mois précédent), Saison (coefficients mensuels, habitudes annuelles activables), Tendance (6 mois, part prévue hachurée).
- **Comptes** : total, cartes de comptes avec solde prévu fin de période, courbe du solde prévu sur 30 jours (point bas, solde à J+30, dépenses variables incluses ou non), liste des paiements programmés avec leur fréquence, « + Ajouter un paiement programmé ».
- **Régularisation** : état de la synchro (dernière synchro, accès valable jusqu'au…), compteurs, bouton synchroniser, cartes à traiter (nouvelle transaction, écart de montant, libellé à lier, virement interne, saisie non trouvée) avec actions, règles apprises.
- **Opérations** (Accueil › Tout voir, `?screen=ops`) : toutes les opérations par jour, recherche, filtres type et compte, total ; toucher pour modifier ou supprimer ; une opération validée par la banque montre un bandeau et demande confirmation avant d'être modifiée ou supprimée ; ligne « N à venir » vers les paiements programmés.
- **Paiements programmés** (Comptes › Tout voir, `?screen=sched`) : actifs, en pause, terminés ; interrupteur de pause ; toucher pour modifier. Une saisie datée dans le futur (pastille date de l'écran Ajout, bouton « Programmer ») devient un paiement programmé.
- **Graphiques chiffrés** : axes et valeurs arrondies à l'euro (cumul, jours, donut, coefficients, tendance, solde prévu avec point bas et lecture au toucher) ; habitudes annuelles supprimables et restaurables.
- **Période** : le bouton date de l'accueil choisit jour, semaine, mois ou année ; budget au prorata, prévision pour le mois en cours seulement.
- **Budget** (Réglages › Comptes et budget, `?screen=budget`) : budget mensuel par compte, budgets des catégories, état de la répartition (non réparti, réparti, dépassement). Compte par défaut et filtre de l'accueil au lancement dans la même section.
- **Correction d'écart** (Synchro › carte « Écart de solde » › Corriger l'écart, `?screen=gap`) : pour un compte, solde app, solde banque et écart décomposé (manquantes dans l'app, absentes de la banque, en attente à la banque, avant la période) ; période depuis le 1er du mois, remontable ; décalage toléré ± 3, 7 ou 15 jours ; liste des saisies pointées avec l'historique de la banque (pastille « banque +N j »), filtres À traiter, En attente, Pointées ; actions C'est la même / Pas la même, Ajouter, Associer… (sans limite de décalage), Autre compte, Supprimer, Ajuster le solde en dernier recours, Terminer quand l'écart est expliqué. Spec : `.scratch/balance-gap/spec.md`.
- **Réglages** : palette (Pastel, Océan, Sunset, Sauge), catégories de dépenses et de revenus (+ Ajouter), synchro au lancement, verrouillage biométrique, **données** (exporter une sauvegarde, restaurer, importer un tableur avec aperçu et correspondances des comptes et catégories), accès bancaire (renouveler, ajouter une banque).

## Hors périmètre pour l'instant

Doc utilisateur, iOS, multi-utilisateur, export tableur, sauvegarde automatique ou cloud.
