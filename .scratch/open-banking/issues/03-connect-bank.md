# Connexion d'une banque

Status: ready-for-agent
Type: task
Blocked by: B02
UI: oui

Spec: `../spec.md`

## À faire

- Décider et documenter la `redirect_url` (spec) ; configurer le lien profond Android (`app_links`).
- Réglages › Accès bancaire › « Ajouter une banque » : liste des banques (recherche), puis `startAuth` → navigateur externe (`url_launcher`) → retour → `createSession` → écran d'association des comptes bancaires aux comptes de l'app (ou création d'un compte), `valid_until` affiché, « Renouveler l'accès ».
- Le navigateur et le lien de retour passent par une interface (`AuthBrowser`) : fake dans les tests.

## Critères d'acceptation

- [ ] Parcours complet sur fakes (client HTTP mocké + `AuthBrowser` fake qui renvoie un `code`) : 2 comptes bancaires associés à Compte courant et Compte joint.
- [ ] `state` différent au retour → erreur, aucune session créée.
- [ ] La carte Accès bancaire affiche « Accès actif · renouveler avant le <date> » ; 7 jours avant l'échéance, une alerte s'affiche sur l'accueil.
- [ ] E2E (fakes) : ajouter une banque et associer un compte.
- [ ] (humain) Parcours réel avec la vraie banque sur le téléphone : noté dans `## Comments`.
