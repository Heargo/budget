# Plus de carte noire : Comptes, Synchro, Budget

Status: ready-for-agent
Type: task
Blocked by: U10, U11, U12
UI: oui

Spec: `../spec.md` (Plus de carte noire)

## À faire

- Passer en carte blanche, conformes à la maquette :
  - `accounts_screen.dart` : carte « Total sur N comptes » (`?screen=accts`) : total `ink`, pastille synchro inchangée, bouton Budget en contour `#D5D5DB`, texte `ink` ;
  - `sync_screen.dart` : en-tête « Open banking · N comptes » (`?screen=sync`) : tuiles de chiffres sur `bg`, libellés `#66666E` ;
  - `budget_screen.dart` : récapitulatif « Budget des comptes » (`?screen=budget`) : piste de la jauge `#EFEFF2`.
- Si un résumé noir existe sur l'écran des paiements programmés ou la carte Connexion bancaire des réglages, même traitement.
- Supprimer `lib/ui/widgets/dark_card.dart` s'il n'a plus d'usage (U10 à U12 retirent ceux des statistiques et du solde prévu).
- Vérifier visuellement contre la maquette, palettes Pastel et Océan.

## Critères d'acceptation

- [ ] Comptes, Synchro et Budget n'ont plus de carte à fond `ink` ; textes et chiffres restent lisibles (contraste ≥ 4,5:1 pour les libellés secondaires).
- [ ] `grep -rn DarkCard lib/` ne trouve rien.
- [ ] Les tests existants de ces écrans passent (textes et clés inchangés).
- [ ] E2E : la suite passe.
