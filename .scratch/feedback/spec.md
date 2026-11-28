# Spec : retours du premier essai (U)

Status: ready-for-agent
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

- **Date de l'accueil (U03)** : le bouton mois ouvre un sélecteur de mois ; l'accueil affiche alors les dépenses de ce mois (total, catégories, opérations). La prévision et le « reste à dépenser » ne s'affichent que pour le mois en cours ; un mois passé montre le réel seul. Pas de mois futur. Un appui sur « Revenir à ce mois » (ou le mois courant dans le sélecteur) revient au mois en cours. *À confirmer par l'utilisateur.*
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
