# ADR-0009 — Indicateurs d’ennemis hors écran

- Date : 2026-12-31
- Statut : Accepté
- Implémentation : à réaliser

## Contexte

Depuis ADR-0006 et ADR-0008, la caméra suit le joueur dans un monde étendu, continu horizontalement. Des ennemis peuvent subsister hors du champ visible. Le joueur doit pouvoir les localiser sans modifier la simulation.

## Décision

Intégrer au HUD un composant indépendant `OffscreenEnemyIndicators` qui dessine un triangle rouge de 16 pixels par ennemi hors écran, orienté vers l’extérieur.

- Au-dessus ou en dessous : projeter X sur le bord supérieur ou inférieur.
- À gauche ou à droite : projeter Y sur le bord correspondant.
- Hors écran sur les deux axes : placer le triangle au coin correspondant, orienté vers la diagonale extérieure.
- Aucun indicateur pour un ennemi visible, détruit ou en attente de suppression, ni pendant le Game Over.
- Actualiser les positions en continu selon les déplacements des ennemis, de la caméra et les dimensions de la vue.

Utiliser le groupe existant `enemies` et les transformations monde/écran de Godot. Dessiner les triangles avec `CanvasItem.draw_colored_polygon()`, sans créer un nœud par ennemi. Le HUD reste indépendant des collisions et de la logique de déplacement.

## Alternatives et conséquences

Le radar, l’affichage de la distance, la variation de taille et le regroupement des triangles superposés sont écartés pour cette première version (KISS). Les indicateurs peuvent donc se superposer. La taille reste constante dans les coordonnées d’affichage du HUD. Aucun changement de comportement des ennemis ni de score.

## Validation

Tests automatisés selon TDD : quatre bords, quatre coins, absence pour un ennemi visible, plusieurs ennemis, déplacement de caméra, redimensionnement, destruction, Game Over et redémarrage. Exécuter les suites existantes et vérifier visuellement la lisibilité et la position des triangles avec F5.

Cette fonctionnalité précède les tirs ennemis.
