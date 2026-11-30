# Spec : économies et comptes d'épargne (W)

Status: ready-for-agent
Date: 2026-11-29

Maquette : `docs/product/maquette/index.html` : Statistiques › onglet **Épargne** ; Comptes › crayon d'un compte › « Compte d'épargne ».

## But

Retour : « Ajouter dans Statistiques un graphique pour visualiser les économies par mois / années, avec deux options : une option "brute" et une option qui regarde uniquement les comptes d'épargne (ajouter une option pour marquer un compte comme compte d'épargne). »

## Décisions

### Compte d'épargne (W01)

- **Révisé le 2026-11-30** : l'app a déjà un type de compte `AccountKind.savings` (« Épargne »), choisi dans la feuille de compte (Courant / Joint / Épargne), renseigné par l'import de l'ancienne app (`legacy.isSavings`) et porté par le Livret A de `DemoData`. Un « compte d'épargne » est donc un compte de type Épargne : pas de nouveau champ, pas de migration, pas de changement de sauvegarde.
- Carte du compte dans Comptes : pastille « Épargne » (fond blanc, 10, 600) à côté du nom pour un compte de type Épargne (comme la maquette).
- Import du tableur (E04), qui crée aujourd'hui tous les comptes en Courant : type Épargne si le nom contient « livret », « épargne » ou « LDDS », ou le mot « LEP » ou « PEL » (sans casse ni accents). L'utilisateur peut corriger dans la feuille.
- La maquette montre un interrupteur « Compte d'épargne » dans « Modifier le compte » ; dans l'app, c'est le choix de type existant qui joue ce rôle.

### Onglet Épargne des Statistiques (W02)

- Troisième onglet « Épargne » : Évolution, Catégories, Épargne, Saison, Tendance.
- Sur cet onglet, la ligne de pastilles de comptes (filtre des autres onglets) est remplacée par **deux pastilles** : « Tous les comptes » et « Comptes d'épargne ». Pas d'autre sélecteur. Le filtre de comptes des autres onglets n'est pas modifié.
  - **Tous les comptes** (économies brutes) : revenus − dépenses de la période, sur tous les comptes actifs. Les virements entre comptes de l'app sont exclus (ni revenu ni dépense). Peut être négatif.
  - **Comptes d'épargne** : variation du solde de tous les comptes de type Épargne sur la période = versements (virements entrants, revenus) − retraits (virements sortants, dépenses) + intérêts (revenus sur ce compte). Aucun compte d'épargne ⇒ carte « Aucun compte d'épargne » avec un texte et un bouton « Ouvrir Comptes ».
- Unité : « Par mois » (12 derniers mois, mois en cours compris) ou « Par année » (toutes les années de l'historique, année en cours comprise).
- Graphique en barres sur carte blanche, autour d'une ligne zéro : positif en `positive` `#1F7A55`, négatif en `negative` `#B8322B` ; période en cours hachurée (incomplète). Étiquettes des mois en initiales (D J F M …) ; années en entier. Valeurs : sur toutes les barres en mode année ; en mode mois, seulement sur la barre sélectionnée (pas de chevauchement, règle 3 de U10).
- Toucher une barre la sélectionne (contour `ink`, les autres à 55 %) ; défaut : la période en cours. Sous le graphique, un encadré de détail (`p.bg`) :
  - Tous les comptes : « Mars 2026 », Revenus, Dépenses, Économies ;
  - Épargne : Versements, Retraits, Intérêts, Variation ;
  - période en cours : « · en cours » (mois) ou « · jusqu'à fin nov. » (année).
- Légende : Mis de côté, Dépensé plus que gagné (tous les comptes) ou Retiré (épargne), En cours.
- Trois tuiles blanches : Total (12 mois / depuis la première année), Moyenne (par mois / par an), Taux d'épargne (tous les comptes : économies / revenus) ou Part des revenus (épargne : variation / revenus de tous les comptes).
- Carte « Comment c'est calculé ? » avec le texte du mode.
- Historique insuffisant (moins d'un mois complet) : message U10 à la place du graphique.
- Calcul dans le domaine (Dart pur) : `savingsByPeriod(transactions, accounts, mode, unit, today)` → liste de périodes avec revenus, dépenses, versements, retraits, intérêts, valeur.

### Hors périmètre

- Objectifs d'épargne, projection de l'épargne, placements (valorisation de marché).
