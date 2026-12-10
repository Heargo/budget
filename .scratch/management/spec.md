# Spec : décaler l'échéance d'un paiement programmé (G, suite)

Status: ready-for-agent
Date: 2026-12-10

Maquette : `docs/product/maquette/index.html`, `?screen=sched` › toucher un paiement › pastille date (feuille « Prochaine échéance »). Validée le 2026-12-10.

Les décisions de G01 à G11 sont dans `.scratch/archived/management/spec.md`.

## But

Retour d'usage : il faut pouvoir modifier la date d'un paiement régulier. Une banque, un employeur ou un bailleur décale souvent un prélèvement d'un ou deux jours, une fois ou pour de bon.

## Constat (code actuel)

- En modification d'un paiement programmé (`AddScreen(editingScheduled:)`, G03), la pastille date affiche `recurrence.start`, la première échéance, souvent passée, et pas la prochaine.
- Enregistrer reprend `_repeat ?? scheduledEdit.recurrence` et ignore la date choisie : changer la date ne change rien.
- Le sélecteur de date est celui de la saisie (U02, G02). Il ne propose pas de choisir entre décaler une seule échéance ou toute la série.

## Décisions

### Feuille « Prochaine échéance »

- En modification d'un paiement programmé, la pastille date affiche la **prochaine échéance** (`nextDue`, ou la date décalée si elle existe) et ouvre une feuille propre, pas le sélecteur de la saisie.
- La feuille contient :
  - le titre « Prochaine échéance » et la ligne « <libellé> · prévue le <date> » ;
  - pour un paiement qui se répète, un choix à deux segments : **« Cette échéance »** (par défaut) ou **« Toute la série »**. Ce choix n'existe pas pour un paiement « une fois » ;
  - un calendrier mensuel (`CalendarDatePicker`) : la date prévue est marquée, la nouvelle est sélectionnée ;
  - un encart qui décrit l'effet avant de valider, puis le bouton « Valider ».
- Bornes : à partir de **demain** (`Clock`). L'échéance du jour est déjà matérialisée : on modifie alors l'opération. Borne haute :
  - « Cette échéance » : la veille de l'échéance suivante d'origine. Une échéance décalée ne double pas la suivante.
  - « Toute la série » et « une fois » : le 31 décembre de l'année suivante, comme G02.
- Valider ferme la feuille. Le décalage s'applique à « Enregistrer », comme les autres champs. Le message de confirmation le décrit.

### « Cette échéance » : un décalage ponctuel

- `ScheduledPayment` gagne au plus **un décalage** : `shift: (DateTime from, DateTime to)?`, où `from` est l'échéance d'origine et `to` la nouvelle date. Un seul suffit : seule la prochaine échéance est décalable, et le décalage est consommé à sa matérialisation.
- Matérialisation (`materializeDueOccurrences`) : l'échéance `from` est créée à la date `to`, une seule fois, avec `scheduledPaymentId`. Ensuite `materializedThrough` vaut `from` et le décalage est effacé. Les échéances suivantes ne bougent pas.
- Prévisions (prévision du mois, solde prévu, « À venir », Paiements programmés, `operations.upcoming`) : l'échéance compte à la date `to`, jamais aux deux dates.
- Décaler à nouveau la même échéance remplace `to` et garde `from`. Revenir à la date d'origine efface le décalage.
- Pause : un paiement en pause ignore aussi son décalage. À la réactivation, un décalage dont `to` est passé est effacé, sans rattrapage (même règle que G03).
- Modifier ensuite la répétition (« Toute la série » ou feuille Répétition) efface le décalage.
- Liste Paiements programmés : la ligne montre la date `to`, et sa sous-ligne dit « Décalée · prévue le <from> · <compte> ».

### « Toute la série » : la récurrence repart de la nouvelle date

- La récurrence garde son intervalle et repart de la nouvelle date : `start` = nouvelle date, `materializedThrough` inchangé.
- Fin « après N fois » : `CountEnd` garde le **nombre d'échéances restantes**, pas N. Fin à une date : inchangée. Si la nouvelle date dépasse la date de fin, le paiement est terminé : à refuser dans la feuille (jour grisé).
- Mensuel à partir du 29, 30 ou 31 : le dernier jour des mois plus courts. C'est déjà la règle de `Recurrence._raw`, l'encart le dit.
- Un éventuel décalage ponctuel est effacé.
- Les opérations déjà créées ne bougent pas.

### Paiement « une fois »

- `start` prend la nouvelle date. Pas de choix de portée.

### Données

- Drift : deux colonnes nullables (`shiftFrom`, `shiftTo`) sur la table des paiements programmés, migration du schéma, `drift_schemas` à jour.
- Sauvegarde (`backup_codec.dart`) : écrit le décalage s'il existe. Un fichier sans ce champ se lit sans décalage. Version du format inchangée.

### Textes (fr, en)

- Encart : « Date inchangée : le <date> » ; « Seulement le <from> → le <to> » / « Les échéances suivantes restent le <jour> de chaque mois. » ; « À partir du <date> : le <jour> de chaque mois » / « Toutes les échéances à venir suivent la nouvelle date. Les opérations déjà créées ne bougent pas. »
- Message : « Échéance du <from> décalée au <to> · les suivantes ne bougent pas » ; « Échéances décalées à partir du <date> · prévisions mises à jour ».
- Indication sous la pastille, avant d'enregistrer : « décalée du <from> · les suivantes ne bougent pas » ou « série décalée à partir du <date> ».
