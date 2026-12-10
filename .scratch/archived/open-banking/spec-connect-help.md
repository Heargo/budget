# Spec : aide « Connecter votre banque » (B, suite)

Status: ready-for-agent
Date: 2026-12-10

Maquette : `docs/product/maquette/index.html`, `?screen=bankhelp`, ou Réglages › Connexion bancaire › « Comment connecter ma banque ? ». Validée le 2026-12-10.

Les décisions de B01 à B08 sont dans `.scratch/archived/open-banking/` et dans l'ADR 0004.

## But

Retour d'usage : il faut une aide pour connecter le compte à l'API open banking. Le parcours se fait en partie hors de l'app, dans le Control Panel d'Enable Banking, et la seule indication est une phrase (`bankShareHelp`).

## Décisions

- Un écran d'aide, poussé depuis Réglages › Connexion bancaire par le bouton « Comment connecter ma banque ? ». Le même écran s'ouvre depuis la feuille « Configurer l'accès bancaire » (lien d'aide sous `bankShareHelp`).
- Contenu statique et localisé : aucun appel réseau, aucune donnée de l'utilisateur.
- Six étapes, une seule dépliée à la fois (la première au départ). Chacune a un titre, l'endroit où elle se fait, un texte, un éventuel encadré de conseil et une éventuelle action :
  1. **Créer un compte Enable Banking.** Connexion par e-mail sur enablebanking.com : le compte est créé à la première connexion, par un lien reçu par e-mail. Gratuit pour ses propres comptes. Action : ouvrir `https://enablebanking.com/cp` dans le navigateur (frontière navigateur existante).
  2. **Générer la clé dans l'app.** « Générer et sauvegarder », phrase de passe de 12 caractères au moins, puis « Partager le certificat ». Action : ouvrir la feuille de configuration de l'accès.
  3. **Déclarer l'application.** Control Panel › API applications. Le formulaire est validé par « Register ». Champs :
     - Environnement : Production ;
     - Nom ;
     - Description : visible au consentement ;
     - Clé : fournir sa propre clé publique, le certificat de l'étape 2, et pas « Generate in the browser » ;
     - URL de redirection (`bankRedirectUrl`) ;
     - Politique de confidentialité ;
     - Conditions d'utilisation ;
     - E-mail de protection des données.

     Les trois URL ont un bouton « Copier » (presse-papiers). Elles viennent de constantes du code : `bankRedirectUrl` et deux nouvelles constantes pour `privacy/` et `terms/`, sous la même racine.
  4. **Activer en liant ses comptes.** Une application de production commence « Inactive » ; « Activate by linking accounts » la passe « Active » en mode restreint, limitée aux comptes liés. Conseil : ce lien n'autorise que ces comptes, la connexion de l'app se fait à l'étape 6.
  5. **Saisir l'id d'application** : un UUID de 36 caractères. Action : ouvrir la feuille de configuration.
  6. **Ajouter sa banque.** « Ajouter une banque », puis associer les comptes. L'accès dure jusqu'à 180 jours, selon la banque. Action : ouvrir l'écran Ajouter une banque.
- « C'est fait · étape suivante » coche l'étape et déplie la suivante. Un compteur « N / 6 étapes » est affiché en haut. Cette progression n'est pas enregistrée : elle repart de zéro à chaque ouverture.
- Section « En cas de souci », des questions qui se déplient : banque absente de la liste ; on reste sur la page de retour (bouton « Ouvrir Budget », URL de redirection exacte) ; « Clé à régénérer » ; « Accès expiré » ; pourquoi l'empreinte à chaque synchro.
- Note de bas de page : lecture seule, aucun paiement possible ; l'app ne voit jamais les identifiants bancaires.

## Intitulés Enable Banking

Vérifiés le 2026-12-10 dans la doc publique (`/docs/api/control-panel/`, `/docs/api/quick-start/`, `/docs/api/linked-accounts/`) : « API applications », « Register », Sandbox / Production, champs de production (description, data protection email, privacy URL, terms URL), statut « Inactive » puis « Active » en mode restreint, « Activate by linking accounts », id au format UUID.

Non trouvé dans la doc : le libellé exact de l'option « fournir sa propre clé publique ». `bankShareHelp` dit aujourd'hui « Import your own public key ». À vérifier dans le Control Panel ; à défaut, décrire l'option sans la citer, comme le fait la maquette.
