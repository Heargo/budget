# Aide : connecter votre banque

Status: resolved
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

## Baseline

`just test-summary` : 1559 tests, All tests passed!

## Seams

- **Écran d'aide en test widget** (`pumpApp`, `DemoData`), ouvert depuis Réglages (`settings.bankHelp`) et depuis la feuille d'accès bancaire, par les `Key` du ticket. Le navigateur est simulé (frontière existante, ou une méthode d'ouverture de lien ajoutée à côté), et le presse-papiers passe par le canal plateforme simulé du test. Attrape le dépliage, le compteur, la copie des trois URL et son toast, les actions des étapes, la FAQ, la remise à zéro à la réouverture et les textes fr / en. Rate l'app complète.
- **E2E `integration_test/`** : Réglages › aide › cocher les six étapes, le compteur dit « Terminé ».

## Red

- Fichiers de test : `test/ui/screens/settings/bank_help_test.dart`, `integration_test/bank_help_test.dart`, `test/helpers/bank_connection_setup.dart` (le `FakeAuthBrowser` gagne `openLink(Uri)` et la liste `links`)
- Lancer : `flutter test test/ui/screens/settings/bank_help_test.dart` ; `just e2e-file bank_help`
- En échec : 15 tests widget (échec de compilation : `bankPrivacyUrl` et `bankTermsUrl` n'existent pas) + 1 E2E (`settings.bankHelp` absent)
  - Contrat à implémenter : `AuthBrowser.openLink(Uri)` (le fake ne porte pas encore `@override`, à ajouter au green) ; clé `bank.help` pour le lien d'aide de la feuille d'accès ; la réponse de la FAQ 2 contient « Ouvrir Budget » ; l'étape dépliée se reconnaît à la présence de `bankHelp.step.<n>.done` ; en `en`, le compteur contient « 0 / 6 » sans « étapes ».

## Green

- Fichiers : `lib/ui/screens/settings/bank_help_screen.dart` (nouveau), `settings_screen.dart`, `bank_access_sheet.dart`, `lib/domain/auth_browser.dart`, `lib/data/banking/system_auth_browser.dart`, `lib/l10n/app_{fr,en}.arb` (+ fichiers générés), `test/helpers/bank_connection_setup.dart` (`@override` seul)
- Changement : `bankPrivacyUrl`, `bankTermsUrl` et `AuthBrowser.openLink(Uri)` ; écran d'aide (six étapes dépliables, compteur, copie des trois URL avec toast, FAQ, note) ouvert depuis Réglages (`settings.bankHelp`) et la feuille d'accès (`bank.help`) ; `bankShareHelp` aligné sur la spec (option de clé décrite sans la citer, « Register »).
- Suite : 1573 réussis / 0 échoué (baseline 1559 réussis) ; E2E `bank_help` vert.
- Questions ouvertes : `just lint` signale un `unused_import` (`package:budget/application/providers.dart`) dans `test/ui/screens/settings/bank_help_test.dart:1`, fichier rouge intouchable : à retirer à l'étape suivante.

## Review

- Verdict : ship
- Must fix : aucun (lint, format et 18 tests d'aide verts ; l'import inutile signalé au green n'existe plus)
- Consider :
  - lib/ui/screens/settings/bank_help_screen.dart:41-300 — `build` d'environ 280 lignes avec closures locales (copyRow, stepBody, header, card) — extraire des widgets privés (`_StepCard`, `_FaqCard`) si l'écran grossit
  - lib/ui/screens/settings/bank_help_screen.dart:10 — `_controlPanel` en dur dans l'UI — le déplacer à côté de `bankRedirectUrl` si un autre écran en a besoin
  - lib/ui/screens/settings/bank_help_screen.dart:59-81 — listes parallèles titres / où / corps indexées à la main — un petit record `_Step` éviterait les décalages d'index

## Answer

- **Construit** :
  - Écran `lib/ui/screens/settings/bank_help_screen.dart` (`Key('bankHelp')`) :
    - six étapes dépliables, une seule ouverte à la fois ;
    - compteur « N / 6 étapes », puis « Terminé » ;
    - « C'est fait · étape suivante » ;
    - copie de l'URL de redirection, de la politique de confidentialité et des conditions, avec un toast ;
    - actions des étapes : Control Panel dans le navigateur, feuille d'accès bancaire, Ajouter une banque ;
    - FAQ de cinq questions et note de bas de page.
  - Accès depuis Réglages (`settings.bankHelp`) et depuis la feuille d'accès bancaire (`bank.help`).
  - Constantes `bankPrivacyUrl` et `bankTermsUrl` à côté de `bankRedirectUrl`.
  - `AuthBrowser.openLink(Uri)`, implémentée dans `system_auth_browser.dart`.
  - Textes fr et en.
- **Décisions** :
  - `bankShareHelp` décrit l'option « fournir sa propre clé publique » sans la citer : la doc d'Enable Banking ne donne pas le libellé exact. Le bouton est nommé « Register ».
  - La progression n'est pas enregistrée : elle repart de zéro à chaque ouverture.
- **Vérifié** :
  - `just test-summary` : 1573 tests, tous verts (baseline 1559).
  - `just lint` est propre, après le retrait d'un import inutilisé dans le test rouge.
  - `just e2e-summary` passe en entier (63 tests), dont `bank_help`.
  - Pas de capture d'écran : `just shot` échoue sur Linux desktop.
