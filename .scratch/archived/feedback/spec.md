# Spec : retours du premier essai (U)

Status: resolved
Date: 2026-11-28

## But

Corriger ce qu'a remonté le premier essai de l'APK (X01) sur le téléphone, avant de brancher la vraie banque (B). Retours bruts :

1. Clic sur la date (accueil) ne fait rien.
2. Le scroll en fin de page est mal géré : il manque un espace pour voir tout le contenu.
3. Pas possible d'éditer un compte.
4. Dans Mes comptes, le bouton retour ne fonctionne pas.
5. Plutôt qu'un clavier custom, utiliser le clavier natif (ouvert par défaut, focus sur l'affichage du chiffre, qui devient un champ).
6. Il manque la sélection de la date pour l'ajout d'une dépense / d'un revenu.
7. Open banking : ne pas être trop strict sur les dates, certaines banques ont 1 à 3 jours d'écart entre la date réelle et la date affichée.

## Décisions

- **Date de l'accueil (U03)** : le bouton mois ouvre un sélecteur de mois ; l'accueil affiche alors les dépenses de ce mois (total, catégories, opérations). La prévision et le « reste à dépenser » ne s'affichent que pour le mois en cours ; un mois passé montre le réel seul. Pas de mois futur. Un appui sur « Revenir à ce mois » (ou le mois courant dans le sélecteur) revient au mois en cours.
- **Fin de page (U04)** : la marge basse des écrans à onglets vient d'une seule source : hauteur de la barre de navigation + sa marge (16) + l'encart système bas (`MediaQuery.viewPadding.bottom`) + 24 d'air. Plus de `112` / `110` en dur. Cause actuelle : la barre est posée dans un `SafeArea`, donc remonte de l'encart système (barre 3 boutons Android ≈ 48 dp), alors que les listes ont `SafeArea(bottom: false)` et une marge fixe.
- **Retour de Comptes (U05)** : Comptes est un onglet, pas une route : `Navigator.pop` n'a rien à dépiler. Le bouton retour ramène à l'onglet Accueil (`mainTabProvider`). Même chose pour le retour système Android depuis un onglet autre qu'Accueil ; depuis Accueil, il quitte l'app.
- **Modifier un compte (U06)** : la feuille de compte sait déjà modifier (`showAccountSheet(account:)`), mais seul un appui long l'ouvre, ce qui ne se découvre pas. Chaque carte de compte porte un bouton « Modifier » visible (icône crayon, cible 48 dp, `Semantics` bouton). L'appui simple sélectionne toujours le compte (prévision, paiements programmés) ; l'appui long reste.
- **Clavier natif (U01)** : le montant est un `TextField` (`TextInputType.numberWithOptions(decimal: true)`), avec focus automatique à l'ouverture de l'écran Ajout ; le clavier du système s'ouvre. Il garde le style de l'affichage actuel (34, gras, centré, signe et « € » autour). Virgule et point acceptés ; la valeur passe par `parseEuroCents` (A03). Le pavé `AmountKeypad` disparaît ; le bouton Enregistrer reste, visible au-dessus du clavier. Une opération source `bank` / `matched` : champ en lecture seule, pas de focus auto. En édition (S04), pas de focus auto non plus.
- **Date de saisie (U02)** : sous le montant, la mention « Aujourd'hui » devient une pastille date (« Aujourd'hui », « Hier », sinon « jeu. 26 nov. ») qui ouvre `showDatePicker` (locale de l'app). Par défaut aujourd'hui (`Clock`). Bornes : du plus ancien jour raisonnable (1er janv. 2000) à aujourd'hui ; un paiement futur passe par Répétition. Avec une répétition, la date choisie est la date de début de la récurrence. Vaut aussi pour les virements, et en édition d'une saisie manuelle ; verrouillée pour `bank` / `matched` (S04).
- **Tolérance des dates bancaires (U07)** : une banque affiche souvent l'opération 1 à 3 jours après la date réelle (date de comptabilisation), parfois plus avec un week-end.
  - Fenêtre de rapprochement asymétrique : date banque entre **saisie − 2 jours** et **saisie + 5 jours** (au lieu de ±3), pour le rapprochement auto, l'écart de montant et le libellé à lier.
  - Plusieurs candidats : celui dont la date est la plus proche l'emporte s'il est seul à cette distance (sinon, question « Libellé à lier » comme aujourd'hui).
  - Virement interne : les deux jambes à **±3 jours** l'une de l'autre (au lieu du même jour) : deux banques ne comptabilisent pas le même jour.
  - Saisie non trouvée : signalée après **7 jours** sans transaction (au lieu de 5), pour laisser passer une comptabilisation tardive.
  - Enable Banking (B04) : quand la transaction porte `transaction_date` (date réelle), c'est elle qui sert de `BankTransaction.bookingDate` ; sinon `value_date`, sinon `booking_date`. Le chevauchement de 7 jours de la synchro (ADR 0005) reste.

## Deuxième série (U08 à U13), 2026-11-29

### But

Retours bruts :

1. « Améliore la card récap de l'accueil : pas de reste à dépenser ni de soit par jour, plutôt la valeur restant sur le compte, anonymisée (afficher au clic dessus). »
2. « La card est trop noire, ça rend les choses moins lisibles. » Quatre pistes comparées (carte blanche, carte pastel, deux cartes, sans carte) : la carte blanche est retenue.
3. « Les toasts (ex. habitude supprimée) sont ancrés en bas, il faudrait qu'ils soient ancrés en haut, dans un design cohérent avec l'app. »
4. « Fais une passe sur les graphiques des statistiques en priorité (mais regarde le reste aussi) : il y a des données pas très lisibles et pas de légende. »

### Décisions

- **Carte récap blanche (U08)** : la carte de l'accueil n'est plus noire. Même structure, fond blanc (`card`), texte `ink`, libellés secondaires gris `#66666E`, séparateur `#EFEFF2`. Anneau : piste `#EFEFF2`, arc `accent` de la palette. La pastille de statut garde ses couleurs (`a2`, `a3`, `a1`) ; « Pas de budget » passe sur `#EFEFF2`. La tuile du solde est sur `soft`. Seule la carte de l'accueil change : les autres `DarkCard` (Statistiques, Comptes, Synchro, Budget) restent noires.
- **Solde sur la carte récap de l'accueil (U08)** :
  - Les tuiles « Reste à dépenser », « Soit par jour » et « Moyenne par mois » (année) disparaissent. Elles sont remplacées par une seule tuile pleine largeur, « Solde des comptes ».
  - Valeur : le solde actuel (aujourd'hui, `Clock`) des comptes du filtre de l'accueil. « Tous les comptes » = somme de tous les comptes, livret compris, comme le total de l'écran Comptes (`totalBalanceProvider`). Un compte filtré = son solde (`accountBalanceProvider`), libellé « Solde · <nom du compte> ».
  - Le solde ne dépend pas de la période affichée (jour, semaine, mois, année, passée ou non) : la tuile est toujours là, sous la prévision ou sous la mention « Période passée ».
  - **Masqué par défaut** : « •••• € » et une icône œil barré. Toucher la tuile affiche le montant (icône œil) ; la retoucher le masque. C'est pour pouvoir montrer l'écran sans montrer son argent.
  - L'état affiché/masqué est en mémoire seulement, jamais persisté : masqué à chaque lancement, et de nouveau masqué quand l'app passe en arrière-plan (`AppLifecycleState.paused`). Changer de filtre ou de période ne le change pas.
  - Accessibilité : la tuile est un bouton (`Semantics(button: true)`, cible ≥ 48 dp) annoncé « Afficher le solde » ou « Masquer le solde » ; masqué, le montant n'est pas lu par TalkBack.
  - Maquette : `docs/product/maquette/index.html`, carte récap de l'accueil.
- **Toasts en haut (U09)** :
  - Un seul composant de toast pour toute l'app, à la place des `SnackBar` Material (ancrés en bas, gris foncé).
  - Position : en haut de l'écran, sous l'encart système (`MediaQuery.viewPadding.top`) + 16, marges latérales 16. Au-dessus du contenu et des feuilles, jamais caché par le clavier ni par la barre de navigation.
  - Style (maquette) : carte blanche, rayon 20, ombre douce, hauteur ≥ 56 ; pastille ronde 28 à gauche ; texte `ink` 13, poids 500, sur 2 lignes au plus ; action éventuelle (« Annuler ») en bouton pilule sur `soft`, cible ≥ 44.
  - Deux sortes : **succès** (pastille `a2`, coche) pour une action faite (habitude supprimée, sauvegarde enregistrée, catégorie créée) ; **avertissement** (pastille `a3`, « ! ») pour une saisie refusée (« Saisissez un montant », « Donnez un nom à la catégorie », opération verrouillée par la banque).
  - Entrée : glisse du haut et apparaît en fondu (220 ms) ; sortie en fondu. Durée : 2,6 s, ou 4,5 s avec une action. Un nouveau toast remplace celui affiché. Un glissement vers le haut le ferme.
  - Accessibilité : annoncé par TalkBack (`Semantics(liveRegion: true)`), l'action est un bouton sémantique ; si les animations sont désactivées (`MediaQuery.disableAnimations`), pas de glissement.
  - Maquette : `docs/product/maquette/index.html`, bloc `hasToast` (essai : Statistiques › Saison › supprimer une habitude ; Ajout › Enregistrer sans montant).
- **Lisibilité des graphiques (U10, U11, U12)** : constat sur captures de l'app (DemoData) et de la maquette, le 2026-11-29.
  - Constat app : graphiques sur cartes noires (`DarkCard`) alors que la maquette les met sur cartes claires ; aucune légende (Évolution, Tendance, Saison, Solde prévu) ; étiquettes posées sur les courbes qui se chevauchent (« 2 450 € » sur l'axe, « 2 043 € » sur la projection, « Budget » sur la ligne) ; chiffres de 8 à 9 px (12 coefficients serrés sur Saison, « 2 043 € / +54 € / prévu » empilés sur Tendance) ; Évolution sans moyenne 3 mois ni même mois N−1 ; barres à « 0 € » et coefficients tous à 1,00 sans message quand l'historique manque ; ligne pointillée de Saison invisible.
  - Constat maquette (corrigé) : étiquettes de courbes en collision, légende des catégories coupée sur deux lignes, chiffres de 8 px.
  - Règles pour tous les graphiques :
    1. **Cartes claires** : fond pastel de la palette (`a1` Évolution, `a2` Dépenses par jour et Saison, `a3` Tendance) ou blanc (Catégories, Solde prévu), texte `ink`. Plus de graphique sur carte noire.
    2. **Une légende sous chaque graphique à plusieurs séries ou repères**, séparée par un filet : pastille ou trait au style exact de la série, libellé, et la valeur quand elle a un sens (Évolution : « Ce mois 2 043 € », « Projection 2 376 € », « Moy. 3 mois », « Nov. 2025 », « Budget »). Un composant partagé (`ChartLegend`), `Semantics` en liste.
    3. **Pas d'étiquette posée sur une courbe** : les valeurs vont dans la légende ou sous les barres. Seuls restent sur le tracé les graduations de l'axe, avec un liseré de la couleur du fond.
    4. **Taille minimale 10** pour tout chiffre ou libellé de graphique, 11 pour les valeurs de légende ; chiffres tabulaires.
    5. **Barres** : valeur sous le libellé de la barre (Tendance), ou au-dessus seulement si elle tient sans chevauchement (Dépenses par jour) ; Saison n'affiche que les mois prévus et les écarts marqués (≥ 1,15 ou ≤ 0,95).
    6. **Catégories** : donut en haut (150), légende en lignes alignées dessous (pastille, nom, %, montant à droite), jamais coupée.
    7. **Historique insuffisant** : un message (« Pas encore assez d'historique : il faut N mois de dépenses ») à la place de barres à 0 € ou de coefficients tous à 1,00 ; une série absente (moyenne, N−1) disparaît aussi de la légende.
    8. **Solde prévu** : légende Solde prévu / Rentrée / Prélèvement / Point bas ; plus d'étiquette « Point bas » sur la courbe (la tuile la donne).
  - Maquette : `docs/product/maquette/index.html`, onglets Statistiques et carte Solde prévu de Comptes.
- **Plus de carte noire (U13)** : décidé le 2026-11-29 (« passe-les en blanc »). Toutes les cartes noires restantes passent en blanc, sur le modèle de U08 : fond `card`, texte `ink`, libellés secondaires `#66666E`, tuiles internes sur `bg`, pistes et filets `#EFEFF2`, boutons contour `#D5D5DB`. Concerne le total de Comptes, l'en-tête de Synchro, le récapitulatif de Budget, le résumé des paiements programmés et la carte Connexion bancaire des réglages (maquette). Le noir `ink` reste pour les boutons principaux, la barre de navigation, l'en-tête de Statistiques, l'onglet ou la pastille sélectionnés. Une fois U10 à U13 faits, `DarkCard` n'a plus d'usage et disparaît.
