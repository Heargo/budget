# Spec : habitudes annuelles sans double comptage (H)

Status: ready-for-agent
Date: 2026-11-28

## But

Retour d'essai : la liste des habitudes annuelles (Statistiques › Saison) est interminable. Il ne faut y voir que les grosses dépenses ponctuelles qui reviennent chaque année (anniversaires, cadeaux, vacances, Black Friday). Surtout, l'estimation doit être juste : **une dépense passée ne doit compter que dans une seule des composantes de la prévision** (ADR 0006).

## Constat (code actuel)

- `detectAnnualHabits` (`lib/domain/forecast/annual_habits.dart`) regroupe par catégorie, ou par libellé sans catégorie, toute fenêtre de 15 jours présente deux années. Une catégorie de tous les jours (Courses, Resto) remplit toutes les fenêtres de toutes les années : on obtient des dizaines de fausses habitudes.
- La prévision additionne sans exclusion mutuelle :
  - la **moyenne journalière variable** des 3 derniers mois (`month_forecast.dart`), qui n'exclut que les opérations portant un `scheduledPaymentId` ;
  - les **coefficients saisonniers** (`seasonality.dart`), calculés sur toutes les dépenses (`lib/application/forecast.dart`, `stats.dart`) ;
  - les **échéances programmées** ;
  - les **habitudes annuelles**.
- Doubles comptes qui en résultent :
  1. Fausses habitudes du quotidien, déjà dans la moyenne journalière.
  2. Une vraie habitude tombée dans les 3 derniers mois (cadeaux de Noël en décembre) gonfle la moyenne journalière de janvier à mars, en plus d'être comptée à sa date.
  3. Les habitudes gonflent le coefficient de leur mois (décembre à 1,34 à cause de Noël), puis sont ajoutées une seconde fois.
  4. Les opérations passées d'un paiement régulier qui n'ont pas de `scheduledPaymentId` comptent dans la moyenne variable et dans l'échéance. C'est le cas de tout l'historique importé (tableur E04, sauvegarde L02 / L03 : loyer, abonnements…). Elles peuvent aussi produire une habitude annuelle pour un abonnement annuel.

## Décisions

- **Une classification unique** de chaque dépense passée, fonction pure du domaine, utilisée par toutes les prévisions et les statistiques de saison :
  - `scheduled` : la dépense porte un `scheduledPaymentId`, **ou** elle correspond à une occurrence d'un paiement programmé : même compte, même montant à 1 € près, date à ±3 jours d'une occurrence de sa récurrence, libellé proche ou même catégorie. Il peut s'agir d'une occurrence antérieure à la création du paiement, si sa récurrence prolongée en arrière y tombe.
  - `habit` : la dépense appartient au groupe d'une habitude annuelle détectée (règles ci-dessous).
  - `variable` : tout le reste (hors virements et revenus, ignorés comme aujourd'hui).
- **Détection des habitudes**, appliquée aux seules dépenses qui ne sont pas `scheduled` :
  - un groupe (catégorie, ou libellé normalisé sans catégorie) est **régulier** s'il a des dépenses dans au moins 6 des 12 mois calendaires précédant aujourd'hui, en comptant aussi les dépenses rattachées à un paiement programmé (une catégorie à prélèvement mensuel programmé plus deux factures de régularisation par an est régulière). Ces dépenses `scheduled` restent exclues du calcul des occurrences d'une habitude. Un groupe régulier ne produit **aucune** habitude : sa dépense est couverte par la moyenne journalière et la saisonnalité ;
  - une habitude doit avoir une moyenne par occurrence d'au moins **30 €** ;
  - le reste des règles ne change pas : fenêtre de 15 jours, au moins deux années, montant estimé = moyenne des occurrences.
- **Chaque composante sur sa part** :
  - moyenne journalière variable : dépenses `variable` seulement ;
  - coefficients saisonniers : dépenses `variable` seulement ;
  - échéances : paiements programmés (inchangé) ;
  - habitudes : habitudes activées (inchangé).
  - Une habitude **désactivée** par l'utilisateur redevient `variable` : elle n'est pas perdue, elle retombe dans la moyenne et la saisonnalité.
- **Liste des habitudes** (Saison) : triée par montant estimé décroissant. Seules les habitudes d'au moins **50 €** sont visibles. Les autres sont repliées sous une ligne « N autres habitudes » qu'on peut déplier, avec toujours leur interrupteur. Toutes les habitudes activées comptent dans la prévision, visibles ou non.
- L'ADR 0006 est amendé (définitions de la moyenne journalière, du coefficient saisonnier et de l'habitude annuelle).
- Les valeurs de la démo (`DemoData` / `history.dart`) et les chiffres attendus par les tests P01 / P02 / P03 / T03 changent en conséquence. Les nouvelles valeurs sont recalculées et justifiées dans le ticket.
