# Ordre de développement

Status: proposed (2026-11-27)

Tickets répartis en 26 features, chacune avec son code : `foundations/` (F), `model/` (M), `entry/` (S), `dashboard/` (D), `accounts/` (A), `forecast/` (P), `stats/` (T), `settings/` (R), `reconciliation/` (Z), `import-export/` (E), `android/` (X), `open-banking/` (B), `feedback/` (U, retours d'essai), `legacy-backup/` (L, sauvegarde de l'ancienne app), `habits/` (H, habitudes sans double comptage), `icons/` (I, icônes de catégorie), `management/` (G, gérer opérations, paiements programmés et habitudes), `diagnostics/` (J, journal de l'application), `labels/` (K, libellés des opérations), `conformity/` (C, conformité à la maquette), `auto-backup/` (V, sauvegarde automatique), `savings/` (W, économies et comptes d'épargne), `balance-gap/` (Q, correction d'écart), `bank-links/` (N, associations bancaires), `joint-account/` (Y, compte joint), `release/` (O, publication sur le Play Store). `S02` = `.scratch/entry/issues/02-*.md`.

L'ordre suit les lignes `Blocked by:`, et à l'intérieur :

1. **Une app utilisable tôt, sans banque** : saisie, accueil et comptes d'abord ; l'app sert dès la phase 3 en saisie manuelle.
2. **Le domaine avant les écrans** : récurrences et prévisions sont des fonctions pures testées avant d'être affichées.
3. **Les données de démo de la maquette partout** : `DemoData` (M01, complété en P02) sert à `just run`, aux tests widget et aux E2E ; les chiffres des critères d'acceptation en viennent.
4. **L'historique avant l'APK** : l'import du tableur (E) fait entrer des années de données réelles, qui nourrissent saisonnalité et habitudes annuelles ; la sauvegarde protège ces données avant les premiers essais sur le téléphone.
5. **L'open banking à la fin** : le rapprochement est construit et testé avec une source simulée (Z), puis l'APK Android (X01), puis Enable Banking (B), qui dépend de briques propres à Android.

Le prochain ticket est la première ligne non cochée dont tous les bloquants sont cochés. Cocher la ligne fait partie de l'étape 8 de `docs/dev/workflow.md`.

Les retours de review facultatifs laissés de côté sont regroupés dans `.scratch/FOLLOWUPS.md`, pour une passe de nettoyage.

## Phase 1 : fondations

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 1 | **F01** Bootstrap du projet Flutter | `just`, tests, E2E : sans ça, pas de workflow. | aucun |
| ✓ | 2 | **M01** Types du domaine, base Drift et données de démo | Le vocabulaire et les données de tous les tickets suivants. | F01 |
| ✓ | 3 | **F02** Thème, palettes et navigation principale | Le cadre visuel de la maquette et la palette modifiable. | F01, M01 |
| ✓ | 4 | **M02** Récurrences et paiements programmés | Le cœur des prévisions et de la saisie répétée. | M01 |

## Phase 2 : saisie

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 5 | **S01** Écran Ajout : dépense, revenu, virement | **Jalon A : on peut saisir ses dépenses.** | F02, M01 |
| ✓ | 6 | **S03** Feuille Nouvelle catégorie | Les catégories personnelles dès la saisie. | S01 |
| ✓ | 7 | **S02** Feuille Répétition | Les paiements programmés, base des prévisions. | S01, M02 |

## Phase 3 : accueil et comptes

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 8 | **P01** Prévision des dépenses du mois | L'accueil l'affiche. | M02 |
| ✓ | 9 | **D01** Accueil : dépenses du mois | **Jalon B : l'écran principal de la maquette.** | F02, M02, P01 |
| ✓ | 10 | **A01** Écran Comptes et gestion des comptes | Plusieurs comptes. | F02, M01 |
| ✓ | 11 | **A02** Paiements programmés : liste, ajout, échéances | Les factures et virements récurrents. | A01, S02 |
| ✓ | 11b | **A03** Saisie des montants et composants partagés (dette de A01) | Robustesse des saisies avant les écrans suivants. | A01 |
| ✓ | 12 | **S04** Modifier ou supprimer une opération | Corriger une saisie. | D01, S02 |

## Phase 4 : prévisions avancées et statistiques

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 13 | **P02** Saisonnalité et habitudes annuelles | Les mêmes mois des années précédentes. | P01 |
| ✓ | 14 | **P03** Solde prévu sur 30 jours | **Jalon C : la prévision de l'argent sur un compte.** | P02, A02 |
| ✓ | 15 | **T01** Statistiques : écran et onglet Évolution | | P02, D01 |
| ✓ | 16 | **T02** Statistiques : onglet Catégories | | T01 |
| ✓ | 17 | **T03** Statistiques : onglet Saison | | T01 |
| ✓ | 18 | **T04** Statistiques : onglet Tendance | | T01 |

## Phase 5 : réglages

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 19 | **R01** Écran Réglages : palette et catégories | Choisir sa palette, gérer ses catégories. | F02, S03 |
| ✓ | 20 | **R02** Modifier ou archiver une catégorie | | R01 |

## Phase 6 : rapprochement (source simulée)

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 21 | **Z01** Moteur de rapprochement | Le risque fonctionnel de la synchro, testé sans banque. | M01 |
| ✓ | 22 | **Z02** Synchro : import, déduplication, décisions | | Z01 |
| ✓ | 23 | **Z03** Écran Régularisation | **Jalon D : toute l'app de la maquette, banque simulée.** | Z02, F02 |

## Phase 7 : import et sauvegarde

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 24 | **E03** Lecture du tableur d'import | Domaine pur, testé sur un classeur synthétique. | M01 |
| ✓ | 25 | **E01** Exporter une sauvegarde | Le format JSON (ADR 0007) et la section Données des réglages. | R01, M01 |
| ✓ | 26 | **E02** Restaurer une sauvegarde | | E01 |
| ✓ | 27 | **E04** Importer un tableur | **Jalon E : l'historique réel dans l'app.** | E03, E01, Z02 |

## Phase 8 : Android

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 28 | **X01** Build Android (APK release) | Les tickets B dépendent du Keystore, de la biométrie et des liens profonds. | Z03 |

## Phase 8b : retours du premier essai

Retours de l'essai de l'APK, avant la vraie banque. U07 avant B04 : le rapprochement doit tolérer les dates bancaires décalées.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 28a | **U05** Retour depuis l'onglet Comptes | Bug : le bouton ne fait rien. | aucun |
| ✓ | 28b | **U04** Marge de fin de page sous la barre de navigation | Bug : fin des listes masquée sur Android. | aucun |
| ✓ | 28c | **U06** Modifier un compte depuis sa carte | L'appui long ne se découvre pas. | aucun |
| ✓ | 28d | **U01** Saisie du montant au clavier natif | Remplace le pavé custom. | aucun |
| ✓ | 28e | **U02** Choisir la date d'une saisie | Saisir après coup. | U01 |
| ✓ | 28f | **U03** Accueil : choisir le mois affiché | Le bouton date ne fait rien. | aucun |
| ✓ | 28g | **U07** Tolérance des dates bancaires au rapprochement | Écarts de 1 à 3 jours selon les banques. | aucun |

## Phase 8c : sauvegarde de l'ancienne app

L'historique complet et les vrais soldes, que l'export tableur ne donne pas.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 28h | **L01** Lecture de la sauvegarde de l'ancienne app | Format rétro-ingénié, fixture synthétique. | aucun |
| ✓ | 28i | **L02** Importer la sauvegarde de l'ancienne app | **Historique complet et soldes justes.** | L01 |
| ✓ | 28j | **L03** Paiements réguliers de l'ancienne app | Prévisions dès l'import. | L02, A02 |

## Phase 8d : prévisions sans double comptage

Avec l'historique importé, les fausses habitudes et les doubles comptes faussent la prévision.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 28k | **H01** Habitudes annuelles : détection resserrée, sans double comptage | **Une dépense ne compte qu'une fois dans la prévision.** | L03 |
| ✓ | 28l | **I01** Plus d'icônes de catégorie, en groupes | Retour d'essai : pas assez d'icônes, catégories importées sans équivalent. | aucun |

## Phase 8e : gérer ses saisies

Retours d'usage avec l'historique importé : retrouver, corriger et planifier ses opérations, et lire les graphiques.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 28m | **G01** Liste des opérations : filtrer, modifier, supprimer | Retrouver et corriger une saisie, avertissement sur les opérations validées par la banque. | aucun |
| ✓ | 28n | **G03** Paiements programmés : liste, modification, pause | Gérer ses récurrences sans les supprimer. | aucun |
| ✓ | 28o | **G02** Saisir une opération dans le futur | Une saisie future devient un paiement programmé, modifiable depuis G03. | G01, G03 |
| ✓ | 28p | **G04** Supprimer une habitude annuelle | Retirer une fausse habitude pour de bon. | aucun |
| ✓ | 28q | **G05** Statistiques : chiffres sur les graphiques | Graphiques lisibles sans deviner les valeurs. | aucun |
| ✓ | 28r | **G06** Solde prévu : chiffres sur la courbe | | G05 |
| ✓ | 28r2 | **G10** Conformité à la maquette : icône réglages, en-tête Statistiques, palettes | Écarts visibles dès l'ouverture. | aucun |
| ✓ | 28s | **G08** Compte par défaut | Ne plus changer de compte à chaque saisie. | aucun |
| ✓ | 28t | **G09** Budget mensuel par compte et répartition | Un budget par compte, et des catégories qui le respectent. | G08 |
| ✓ | 28u | **G07** Période affichée : jour, semaine, mois, année | Le budget par période s'appuie sur G09. | G01, G09 |

## Phase 8f : retours d'usage

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 28v | **U08** Accueil : carte récap blanche, solde des comptes masqué | Carte noire peu lisible ; le solde est le chiffre utile, masqué pour montrer l'écran sans montrer son argent. | aucun |
| ✓ | 28w | **U10** Graphiques lisibles : légende partagée, cartes claires, Évolution | Priorité : chiffres illisibles et aucune légende. | aucun |
| ✓ | 28x | **U11** Graphiques lisibles : Catégories, Saison, Tendance | | U10 |
| ✓ | 28y | **U12** Graphique Solde prévu lisible | | U10 |
| ✓ | 28y2 | **U13** Plus de carte noire : Comptes, Synchro, Budget | Même lisibilité partout ; `DarkCard` disparaît. | U10, U11, U12 |
| ✓ | 28z | **U09** Toasts ancrés en haut, au style de l'app | En bas, ils se perdent près de la barre de navigation et du clavier ; style Material qui détonne. | aucun |
| ✓ | 28z2 | **G11** Ordre d'affichage des comptes et des catégories | Retour d'usage : choisir l'ordre des comptes et des catégories partout dans l'app. | aucun |

## Phase 9 : open banking (Enable Banking)

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 29 | **B01** Clé Keystore et configuration de l'accès | Rien ne part vers la banque sans ça. | X01, R01 |
| ✓ | 30 | **B02** Client Enable Banking | | B01 |
| ✓ | 31 | **B03** Connexion d'une banque | | B02 |
| ✓ | 32 | **B04** Synchro avec Enable Banking | **Jalon F : synchro réelle.** | B03, Z02, U07 |
| ✓ | 33 | **B05** Synchro au lancement | | B04 |
| ✓ | 34 | **B06** Conformité à la doc Enable Banking | Consentement plafonné par la banque, statuts, champs optionnels, types de solde, session expirée. | B05 |
| ✓ | 35 | **B07** URL de retour https et permission Internet | Enable Banking refuse le schéma custom ; l'APK release n'avait pas Internet. | B06 |
| ✓ | 36 | **J01** Journal de l'application | La synchro réelle ne fait rien de visible : voir ce qui va pas, sans données sensibles. | aucun |
| ✓ | 37 | **B08** Sauvegarder ou importer la clé privée | Ne pas refaire l'enregistrement Enable Banking à chaque téléphone. | B07 |

## Phase 10 : retours d'usage

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 38 | **K01** Libellé personnalisé et suggestions de libellés | L'ancienne app le permettait ; des suggestions selon catégorie, montant et date évitent de retaper. | aucun |
| ✓ | 39 | **C01** Conformité : feuille Période affichée | Retour d'usage : écrans éloignés de la maquette. | aucun |
| ✓ | 40 | **C02** Conformité : liste des catégories des réglages | Catégories coupées sur une ligne qui défile. | aucun |
| ✓ | 41 | **C03** Conformité : écran Budget mensuel | | C02 |
| ✓ | 42 | **C04** Conformité : écran Régularisation | Titre coupé en deux. | aucun |
| ✓ | 43 | **C05** Conformité : Statistiques | Filtre de comptes absent. | aucun |
| ✓ | 43b | **C06** Graphique Évolution lisible | Courbes difficiles à distinguer. | C05 |
| ✓ | 43c | **C07** Palettes plus vives, 16 couleurs | Plus de choix de couleurs de catégorie et de compte. | aucun |
| ✓ | 44 | **V01** Sauvegarde automatique dans un dossier du téléphone | Ne plus dépendre d'un export manuel. | aucun |
| ✓ | 46 | **W01** Comptes d'épargne : pastille et détection à l'import | Le type Épargne existe déjà ; base de l'onglet Épargne. | aucun |
| ✓ | 47 | **W02** Statistiques : onglet Épargne | Voir ce qu'on met de côté, par mois ou par année. | W01, C05 |
| ✓ | 48 | **T05** Statistiques : onglets défilants et filtre dans l'en-tête | Retour d'usage : cinq onglets serrés et une ligne de pastilles en plus. | aucun |
| ✓ | 49 | **T06** Statistiques › Épargne : « Comptes d'épargne » par défaut s'il y en a, encadrés alignés | Retour d'usage : on vient voir son épargne ; montants décalés d'un encadré à l'autre. | T05 |

## Phase 11 : correction d'écart

Retour d'usage : le solde de l'app dépasse celui de la banque alors que le retard des paiements devrait faire l'inverse. Pointer les saisies avec l'historique de la banque pour trouver les oublis, avec plusieurs jours de décalage possibles.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 50 | **Q01** Pointage d'un compte avec l'historique de la banque (domaine) | Le cœur de l'écran, testé sans UI. | aucun |
| ✓ | 51 | **Q02** Historique bancaire de la période et actions du pointage | | Q01 |
| ✓ | 52 | **Q03** Écran Correction d'écart : lecture et pointage | **Voir d'où vient l'écart.** | Q02 |
| ✓ | 53 | **Q04** Correction d'écart : ajouter, associer, déplacer, supprimer | | Q03 |
| ✓ | 54 | **Q05** Avant la période, ajustement de solde et fin | | Q04 |
| ✓ | 55 | **Q06** Associer à n'importe quelle opération | Retour d'usage : la saisie à associer est souvent déjà appariée ou hors période. | Q04 |
| ✓ | 56 | **Q07** Voir la transaction bancaire liée, badge certifié | Retour d'usage. | Q06 |

## Phase 12 : accueil, le solde d'abord

Retour d'usage : à l'ouverture, on veut savoir ce qui reste sur le compte. Spec : `.scratch/archived/dashboard/spec-balance-first.md`.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 57 | **D02** Accueil : solde en gros, carrousel Par catégorie, À venir en bas | **Le solde visible dès l'ouverture.** | D01 |
| ✓ | 58 | **D03** Accueil : carte Solde prévu dans le carrousel | | D02 |

## Phase 13 : associations bancaires

Retour d'usage : associer une opération à la banque n'est pas assez ergonomique. On part de l'historique de la banque, conservé localement (aucune synchro à l'ouverture). Les listes montrent le statut bancaire de chaque opération. L'écran Correction d'écart et les cartes de Régularisation disparaissent, sans laisser de code mort. Spec : `.scratch/archived/bank-links/spec.md`, maquette `?screen=assoc`.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 59 | **N01** Statut bancaire d'une opération et liaison automatique (domaine) | Les règles, testées sans UI. | aucun |
| ✓ | 60 | **N02** Historique bancaire local et cas d'usage : lier, délier, ajouter | | N01 |
| ✓ | 61 | **N03** Écran Associations : historique de la banque | **Voir la banque comme ses opérations.** | N02 |
| ✓ | 62 | **N04** Drawer d'association : lier automatiquement, choisir, ajouter | **Associer en deux gestes.** | N03 |
| ✓ | 63 | **N05** Icônes de statut bancaire dans les listes d'opérations | | N01 |
| ✓ | 64 | **N06** Synchro : carte Écart de solde avec compteurs et ajustement, fin des cartes de Régularisation | | N02, N05 |
| ✓ | 65 | **N07** Retrait de l'écran Correction d'écart | Plus de code mort. | N04, N06 |
| ✓ | 66 | **N08** Supprimer des transactions de l'historique de la banque | Retour d'usage : un doublon de la banque (ancienne transaction en attente) empêche de lier. | N07 |

## Phase 14 : retours d'usage

Retours d'usage : décaler la date d'un paiement régulier, et une aide pour connecter la banque à Enable Banking. Maquettes validées le 2026-12-10 (`?screen=sched` › un paiement › date, `?screen=bankhelp`). Specs : `.scratch/archived/management/spec-shift-due-date.md`, `.scratch/archived/open-banking/spec-connect-help.md`.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 67 | **G12** Décaler l'échéance d'un paiement programmé | Retour d'usage : la date d'un paiement programmé ne se modifie pas ; une échéance ou toute la série. | aucun |
| ✓ | 68 | **B09** Aide : connecter votre banque | Retour d'usage : le parcours Enable Banking se fait hors de l'app, sans guide. | aucun |

## Phase 15 : compte joint

Demande du 2026-12-26 : dire qui fait chaque opération d'un compte joint, et garder ce compte à jour sur deux téléphones, sans serveur, comme la synchro de Nook. Spec : `.scratch/archived/joint-account/spec.md`, maquettes validées le 2026-12-26 : `?screen=accts` › crayon du compte joint et `?screen=joint`.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 69 | **Y01** Maquettes : qui fait l'opération, compte joint sur deux téléphones | À valider avant de coder. | aucun |
| ✓ | 70 | **Y02** Compte joint : indiquer qui fait l'opération | **Savoir qui a payé quoi.** | Y01 |
| ✓ | 71 | **Y03** Synchro du compte joint entre deux téléphones | **Un seul compte joint, tenu à deux.** | Y02 |

## Phase 16 : publication sur le Play Store

Demande du 2026-12-27 : préparer le dépôt public à publier sur le Play Store, avec une version calculée automatiquement comme dans Nook. Première cible : le test interne. Spec : `.scratch/release/spec.md`.

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 72 | **O01** Version calculée depuis les commits | La base : plus de numéro à la main. | aucun |
| ✓ | 73 | **O02** Identité de l'app, signature et AAB | L'identifiant est définitif au premier envoi. | O01 |
| ✓ | 74 | **O03** CI de contrôle sur les PR | Rien ne vérifie une PR aujourd'hui. | O01 |
| ✓ | 75 | **O04** Workflow de release | **Un tag, un AAB signé à envoyer à la main.** | O02, O03 |
| ✓ | 76 | **O05** Conformité Play Store : données, confidentialité, fiche | Demandé par Google ; coupe la sauvegarde Google des données. | O02 |
|   | 77 | **O06** Mise en service : comptes, clés et premier envoi | **Nos deux téléphones à jour par le Play Store.** Par l'utilisateur. | O04, O05 |

## Phase 17 : dépenses par personne

Demande du 2027-01-01 : voir combien chacun dépense sur le compte joint. Spec : `.scratch/archived/stats/spec-people.md`, maquette validée le 2027-01-01 (`?screen=stats&tab=who`).

| ✓ | # | Ticket | Pourquoi maintenant | Bloqué par |
| - | - | --- | --- | --- |
| ✓ | 78 | **T07** Statistiques › Personnes : les dépenses du compte joint par personne | **Voir qui dépense combien.** | Y02 |
