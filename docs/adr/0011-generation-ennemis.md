# ADR-0011 — Génération spatiale et variabilité des ennemis

Date : 2026-12-31
Statut : Accepté

## Décision
Solution B : bande horizontale de 2560 px centrée sur le joueur, au bord supérieur du monde (centre de l’ennemi 28 px au-dessus). La largeur tient compte de la demi-taille de l’ennemi. Tirages uniformes indépendants de la position X, de la vitesse (75–250 px/s) et de l’intervalle de tir (1–4 s). Les caractéristiques restent constantes pendant la vie de l’ennemi. Paramètres exportés dans Game, générateur RandomNumberGenerator injectable par graine pour les tests. Une seule scène Enemy.

## Conséquences
Le monde reste continu horizontalement. La caméra ne détermine plus les apparitions. Les bonus de soin, les dégâts, la cadence globale d’apparition, le score et les règles de tir hors écran restent inchangés. Cette décision remplace la position d’apparition antérieure et la cadence fixe de l’ADR-0010. Les alternatives largeur fixe du monde et secteurs actifs sont écartées.

## Validation
Tests de génération avec graine fixe, bornes, variation, déplacement et caméra décalée. Recette visuelle et suites Godot à exécuter.
