# Spec : open banking (B)

Status: ready-for-agent
Date: 2026-11-27

## But

Connecter les comptes de l'utilisateur via Enable Banking (offre gratuite, ses propres comptes), synchroniser à l'ouverture de l'app et brancher la synchro sur le rapprochement (Z).

## Décisions

- ADR 0004 (secrets), ADR 0005 (synchro).
- API : `https://api.enablebanking.com`. Authentification : en-tête `Authorization: Bearer <JWT>`, JWT RS256, en-tête `kid` = id d'application, claims `iss: "enablebanking.com"`, `aud: "api.enablebanking.com"`, `iat`, `exp` (≤ 1 h ici). À **revérifier dans la doc officielle** au début de B02 (https://enablebanking.com/docs/api/reference/) : noms de champs, limites, pagination.
- Parcours : `GET /aspsps?country=FR` → l'utilisateur choisit sa banque → `POST /auth` (`access.valid_until` ≤ 180 jours, `aspsp {name, country}`, `state`, `redirect_url`) → navigateur → retour avec `code` → `POST /sessions {code}` → comptes (`uid`) → `GET /accounts/{uid}/balances`, `GET /accounts/{uid}/transactions?date_from=…` (pagination `continuation_key`).
- `redirect_url` : doit être déclarée dans l'application Enable Banking. Vérifier si un schéma custom (`dev.budget.app://bank-callback`) est accepté ; sinon une URL https (App Link Android vérifié, ou page statique qui redirige vers le schéma custom). C'est la première tâche de B03.
- Mapping : `entry_reference` (ou `transaction_id`) → `BankTransaction.reference` ; `credit_debit_indicator` DBIT → montant négatif ; date = `transaction_date` (date réelle) si présente, sinon `value_date`, sinon `booking_date` (écarts de 1 à 3 jours selon les banques, voir `../archived/feedback/spec.md`) ; libellé = `remittance_information` jointes, sinon `creditor.name` / `debtor.name`.
- La clé privée est générée et reste dans l'Android Keystore, liée à l'empreinte ou au code du téléphone (ADR 0004). L'id d'application, les jetons de session et `uid` de comptes sont dans le stockage sécurisé ; la base ne garde que l'association compte app ↔ `uid` chiffré par le stockage.

## Décision B03 : `redirect_url`

- Décision finale (B07) : Enable Banking refuse le schéma custom (« unsupported scheme »). La `redirect_url` envoyée à `POST /auth` et déclarée dans l'application Enable Banking est `https://heargo.github.io/budget/bank-callback/` (constante `bankRedirectUrl` dans `lib/domain/auth_browser.dart`) : une page statique (`docs/bank-callback/index.html`, GitHub Pages) qui renvoie le navigateur vers l'app par un lien `intent://`. L'app écoute toujours `dev.budget.app://bank-callback` (constante `bankCallbackLink`, filtre d'intention dans `AndroidManifest.xml`) ; les deux sont distinctes.
- Première idée (B03, abandonnée) : le schéma custom comme `redirect_url`.
- Retour du navigateur : `url_launcher` (navigateur externe) + `app_links` (flux de liens). Un retour qui arrive après la mort du processus n'est pas repris (à voir à l'essai réel).
- Stockage sécurisé : `session_id`, `valid_until` (ISO UTC), banque (nom, pays) pour renouveler, et l'association `uid` → id de compte (JSON). La base ne reçoit rien de nouveau.
