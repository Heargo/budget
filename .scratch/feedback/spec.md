# Spec : retours d'usage, deuxième série (U)

Status: proposed
Date: 2026-11-29

Suite de `../archived/feedback/spec.md` (U01 à U07). À l'archivage, ses décisions rejoignent ce fichier archivé.

## But

Retour brut : « Améliore la card récap de l'accueil : pas de reste à dépenser ni de soit par jour, plutôt la valeur restant sur le compte, anonymisée (afficher au clic dessus). »

## Décisions

- **Solde sur la carte noire de l'accueil (U08)** :
  - Les tuiles « Reste à dépenser », « Soit par jour » et « Moyenne par mois » (année) disparaissent. Elles sont remplacées par une seule tuile pleine largeur, « Solde des comptes ».
  - Valeur : le solde actuel (aujourd'hui, `Clock`) des comptes du filtre de l'accueil. « Tous les comptes » = somme de tous les comptes, livret compris, comme le total de l'écran Comptes (`totalBalanceProvider`). Un compte filtré = son solde (`accountBalanceProvider`), libellé « Solde · <nom du compte> ».
  - Le solde ne dépend pas de la période affichée (jour, semaine, mois, année, passée ou non) : la tuile est toujours là, sous la prévision ou sous la mention « Période passée ».
  - **Masqué par défaut** : « •••• € » et une icône œil barré. Toucher la tuile affiche le montant (icône œil) ; la retoucher le masque. C'est pour pouvoir montrer l'écran sans montrer son argent.
  - L'état affiché/masqué est en mémoire seulement, jamais persisté : masqué à chaque lancement, et de nouveau masqué quand l'app passe en arrière-plan (`AppLifecycleState.paused`). Changer de filtre ou de période ne le change pas.
  - Accessibilité : la tuile est un bouton (`Semantics(button: true)`, cible ≥ 48 dp) annoncé « Afficher le solde » ou « Masquer le solde » ; masqué, le montant n'est pas lu par TalkBack.
  - Maquette : `docs/product/maquette/index.html`, carte noire de l'accueil.
