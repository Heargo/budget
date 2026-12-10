# Aide : connecter votre banque

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (toutes les sections)

## À faire

- Constantes `bankPrivacyUrl` et `bankTermsUrl` à côté de `bankRedirectUrl` (`lib/domain/auth_browser.dart`), sous la même racine (`…/privacy/`, `…/terms/`).
- Nouvel écran `lib/ui/screens/settings/bank_help_screen.dart` (`Key('bankHelp')`), statique, textes l10n fr / en :
  - en-tête avec retour et compteur `Key('bankHelp.progress')` « N / 6 étapes », « Terminé » à 6 ;
  - encart d'introduction ;
  - six étapes `Key('bankHelp.step.<n>')`, une seule dépliée ; en-tête qui déplie et replie ; bouton `Key('bankHelp.step.<n>.done')` qui coche l'étape et déplie la suivante ; action éventuelle `Key('bankHelp.step.<n>.action')` ;
  - étape 3 : liste des champs ; boutons `Key('bankHelp.copy.redirect')`, `Key('bankHelp.copy.privacy')`, `Key('bankHelp.copy.terms')` qui copient l'URL et affichent un toast (U09) « <champ> copiée » ;
  - section « En cas de souci » : cinq questions `Key('bankHelp.faq.<n>')` qui se déplient ;
  - note de bas de page ; marge basse de U04.
- Actions : étape 1, ouvrir `https://enablebanking.com/cp` par la frontière navigateur existante ; étapes 2 et 5, ouvrir la feuille d'accès bancaire (`bank_access_sheet.dart`) ; étape 6, l'écran Ajouter une banque.
- Réglages › Connexion bancaire : bouton `Key('settings.bankHelp')` « Comment connecter ma banque ? » sous les boutons de la carte. Feuille d'accès bancaire : lien vers l'aide sous `bankShareHelp`.
- `bankShareHelp` : aligner sur la spec (« Register », option de clé publique). Vérifier le libellé exact de l'option dans le Control Panel, sinon le décrire sans le citer.

## Critères d'acceptation

- [ ] Réglages › « Comment connecter ma banque ? » ouvre l'aide ; l'étape 1 est dépliée et le compteur dit « 0 / 6 étapes ».
- [ ] « C'est fait · étape suivante » sur les étapes 1 et 2 : compteur « 2 / 6 étapes », étapes 1 et 2 cochées, étape 3 dépliée et les autres repliées.
- [ ] Étape 3 : « Copier » à côté de l'URL de redirection met `bankRedirectUrl` dans le presse-papiers et affiche « URL de redirection copiée » ; idem pour la politique de confidentialité et les conditions.
- [ ] L'action de l'étape 1 ouvre `https://enablebanking.com/cp` dans le navigateur (frontière simulée en test).
- [ ] Les actions des étapes 2, 5 et 6 ouvrent la feuille d'accès bancaire ou l'écran Ajouter une banque.
- [ ] Une question de « En cas de souci » se déplie et se replie.
- [ ] La feuille d'accès bancaire a un lien vers l'aide.
- [ ] Rouvrir l'aide repart à « 0 / 6 étapes ».
- [ ] Textes présents en fr et en en.
- [ ] E2E : Réglages › aide › cocher les six étapes, le compteur dit « Terminé ».
