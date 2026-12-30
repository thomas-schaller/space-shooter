# ADR-0008 — Défilement horizontal continu

Date : 2026-12-30
Statut : accepté ; remplace le passage horizontal par modulo et le saut de caméra de l’ADR-0007.
Suivi : [ticket #14](https://github.com/thomas-schaller/space-shooter/issues/14)

## Contexte

L’utilisateur a testé le passage et précise qu’il souhaite continuer à gauche sans réapparaître à droite et sans transition. La téléportation du joueur et de la caméra ne répond pas à cette sensation.

## Décision

Les coordonnées horizontales du joueur et de la caméra sont libres : aucun modulo, aucune téléportation, aucune limite latérale. La caméra conserve son suivi aux bords et ne borne que sa coordonnée verticale. Le signal horizontal_wrapped et sa connexion sont supprimés.

Le fond étoilé se répète horizontalement par tuiles de largeur world_size.x. Chaque tuile dessine le même motif déterministe dans ses coordonnées monde. Seules les tuiles visibles et leurs voisines sont dessinées ; le nombre de tuiles ne dépend pas de la distance parcourue. Le décor ne se recale pas sur le vaisseau et reste donc stable pendant le déplacement et les changements de direction.

world_bounds décrit désormais la bande verticale accessible et la tuile de référence du décor, et non une limite horizontale de déplacement. Sa hauteur détermine toujours le plafond, le plancher et la sortie des ennemis. Les apparitions utilisent la vue courante, même loin à gauche ou à droite. Les collisions restent dans le même espace monde ; aucune copie d’entité n’est créée. Le HUD, le score, les soins et le redémarrage conservent leurs contrats.

## Conséquences

Le joueur peut poursuivre dans les deux sens sans retrouver une ancienne frontière. Le décor est répétitif ; les ennemis et soins ne sont pas dupliqués périodiquement. Revenir sur ses pas permet de retrouver des entités encore présentes dans le monde, jusqu’à leur nettoyage habituel. La largeur règle la période du décor, pas celle des positions du joueur. Sur des durées extrêmes, la précision des coordonnées flottantes constitue une limite ; un système de recentrage global n’est pas introduit pour ce prototype.

## Validation

La suite world_wrap_test.gd est adaptée pour vérifier le mouvement continu, image physique par image physique, à gauche et à droite au-delà de trois anciennes largeurs de monde : pas de saut du joueur ni de la caméra, HUD fixe, visibilité du vaisseau et couverture du décor avec un nombre borné de tuiles. Elle conserve les contrôles de limites verticales et de pénalité à la sortie basse du monde. Les onze suites et la persistance interprocessus passent.

Essai F5 restant : maintenir gauche longtemps, inverser vers la droite, observer les étoiles et vérifier l’absence de transition ; tirer, récupérer des soins et rejouer après un long déplacement.
