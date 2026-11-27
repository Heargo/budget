# 0005 Synchro depuis l'appareil

Status: accepted (2026-11-27)

Pas de serveur : l'app appelle Enable Banking directement. La synchro tourne **chaque jour** en arrière-plan (`workmanager`, contrainte réseau) et **au lancement si la dernière a plus de 24 h**. Une synchro récupère les transactions depuis la dernière date synchronisée moins 7 jours (les banques corrigent parfois les jours récents), déduplique par référence bancaire, puis lance le rapprochement. Ce que le rapprochement ne décide pas va à l'écran de régularisation.
