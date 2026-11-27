# 0002 Montants en centimes, horloge injectée

Status: accepted (2026-11-27)

Tous les montants sont des **entiers en centimes** (`Money`), jamais des `double`. Les prévisions et le rapprochement dépendent de la date du jour : le domaine la reçoit en paramètre et l'application lit un **`Clock` injecté**. Les tests figent la date au 2026-11-27 (la date de la maquette) et donnent des résultats stables.
