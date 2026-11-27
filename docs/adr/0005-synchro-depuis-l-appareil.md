# 0005 Synchro depuis l'appareil

Status: accepted (2026-11-27, révisé le 2026-11-27)

Pas de serveur : l'app appelle Enable Banking directement. La clé qui signe les appels exige l'empreinte ou le code du téléphone (ADR 0004), donc **pas de synchro en arrière-plan** : personne n'est là pour s'authentifier.

La synchro tourne **au lancement si la dernière a plus de 24 h** (après authentification ; si le verrouillage biométrique de l'app est activé, la même authentification sert aux deux) et **à la demande** (bouton « Synchroniser » de la Régularisation). Authentification refusée ou annulée : pas de synchro, l'app reste utilisable. Une synchro récupère les transactions depuis la dernière date synchronisée moins 7 jours (les banques corrigent parfois les jours récents), déduplique par référence bancaire, puis lance le rapprochement. Ce que le rapprochement ne décide pas va à l'écran de régularisation.
