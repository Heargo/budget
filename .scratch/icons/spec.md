# Spec : plus d'icônes de catégorie (I)

Status: ready-for-agent
Date: 2026-11-28

## But

Retour d'essai : il n'y a pas assez d'icônes pour les catégories. Le choix actuel en compte 12 (`categoryIconChoices`, `lib/ui/widgets/category_icons.dart`). Depuis l'import de l'ancienne app (L02), la plupart des catégories importées tombent sur l'icône par défaut, faute d'équivalent.

## Décisions

- **Une cinquantaine d'icônes** Material (`Icons.*_rounded`, police déjà embarquée), en **groupes** affichés avec un titre dans le sélecteur :
  - Quotidien : courses, restaurant, café, bar, boulangerie, tabac.
  - Maison : maison, loyer, énergie, eau, internet, téléphone, meubles, bricolage, jardin, ménage.
  - Transport : voiture, carburant, parking, train, bus, vélo, avion, taxi.
  - Santé et soin : santé, pharmacie, sport, beauté, coiffeur.
  - Loisirs : loisirs, cinéma, musique, jeux, livres, voyage, vacances, sorties.
  - Famille et proches : famille, enfants, bébé, animaux, cadeau, amis, anniversaire.
  - Argent : salaire, banque, épargne, investissement, impôts, assurance, remboursement, dons, abonnements, frais.
  - Divers : vêtements, électronique, éducation, travail, autre.
- **Ids stables en français sans accents** (`cafe`, `carburant`, `animaux`…), comme les ids actuels. Les 12 ids existants et les anciens ids de démo (`cart`, `home`, `car`, `fork`…) restent valides et gardent leur icône : aucune migration de base.
- **Libellés d'accessibilité** (tooltip) de chaque icône et titres des groupes dans les deux ARB.
- **Sélecteur** : le même widget sert à la nouvelle catégorie (S03) et à la modification (R02). Les groupes s'affichent dans une zone qui défile dans la feuille, avec une cible de 48 dp par icône. L'icône choisie reste visible quand on rouvre la feuille.
- **Import de l'ancienne app** (L02) : la table `_legacyIcon` de `lib/application/import.dart` couvre toutes les icônes vues dans une vraie sauvegarde : `products`, `cafe`, `transport`, `home`, `present`, `heart`, `sport`, `family`, `education`, `travels`, `bank`, `investing`, `prepaid`, `clothes`, `green_energy`, `friends`, `chandelier`, `purse`, `electronics1`, `return`, `repairs`, `other`. Les catégories déjà importées ne changent pas : l'utilisateur les modifie depuis Réglages (R02).
