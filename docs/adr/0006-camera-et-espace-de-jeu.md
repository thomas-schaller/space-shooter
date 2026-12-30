# ADR-0006 — Caméra aux bords et espace de jeu étendu

Date : 2026-12-30
Statut : accepté ; fait évoluer les limites de déplacement de l’ADR-0001 et le nettoyage de l’ADR-0004.
Suivi : [ticket #12](https://github.com/thomas-schaller/space-shooter/issues/12)

## Contexte

Après v0.1.0, l’utilisateur souhaite que la vue défile en sens inverse du déplacement du vaisseau lorsqu’il approche des bords. Le jeu utilisait jusque-là les coordonnées du viewport comme coordonnées monde, avec un joueur limité à l’écran et aucun décor permettant de percevoir un défilement.

## Décision

Game configure un monde de 2560 × 1440 unités, centré sur la vue initiale de 1280 × 720, et jamais plus petit que le viewport. Player borne son sprite entier dans movement_bounds ; une instance autonome sans limites fournies conserve le comportement limité au viewport.

Une Camera2D indépendante utilise une zone centrale sans défilement. La marge de déclenchement vaut 20 % de chaque bord : la zone centrale occupe donc 60 % de la largeur et de la hauteur. Au-delà, la caméra compense uniquement le dépassement, puis borne son centre pour ne jamais révéler l’extérieur du monde. Le mouvement est calculé après celui des entités pendant le pas physique, sans interpolation retardant la visibilité du vaisseau. Une fois la commande relâchée, la vue reste à sa nouvelle position ; elle ne revient pas automatiquement au centre.

Le fond étoilé est un Node2D fixe dans le monde, dessiné à partir d’une graine constante. Les étoiles servent de repères et défilent à l’inverse de la caméra ; le bord du monde est matérialisé. Le HUD reste dans son CanvasLayer. Aucun asset externe ni dépendance supplémentaire.

ViewBounds convertit le rectangle du viewport en coordonnées monde avec l’inverse de canvas_transform. Les ennemis et soins apparaissent juste au-dessus de la vue réelle. Leur ligne de sortie est mémorisée à l’apparition, dans le monde : un ennemi perd des points uniquement après avoir franchi le bas de sa zone de traversée initiale. Un déplacement ultérieur de caméra ne déplace pas cette ligne et ne crée donc pas de pénalité artificielle. Les objets latéralement hors champ continuent leur trajet et sont nettoyés à cette ligne. Les projectiles mémorisent de même leur ligne de sortie haute à leur création.

Game Over ne supprime plus tous les Node2D directs : seuls le joueur et les membres des groupes enemies, health_pickups et player_projectiles sont retirés. Caméra et fond restent visibles. La caméra cesse de suivre un joueur supprimé ; le rechargement de scène rétablit sa position initiale.

## Conséquences

Les paramètres world_size de Game et edge_margin de Camera permettent d’ajuster l’étendue et le seuil dans l’inspecteur. Les trajectoires, collisions et points se calculent dans le monde. Le score reste comparable au modèle précédent pour une traversée sans mouvement de caméra ; après défilement, un ennemi peut finir son trajet hors champ avant de compter comme échappé.

Les tests de déplacement vérifient désormais les limites du monde et non celles de la vue initiale. La sensation de défilement et l’équilibrage dans cet espace élargi doivent être validés en jouant.

## Alternatives

Déplacer manuellement le décor et toutes les entités opposerait plusieurs systèmes de coordonnées et compliquerait les collisions. Attacher une caméra centrée au joueur ferait défiler le monde dès le moindre déplacement. Un monde infini nécessiterait une génération et un nettoyage différents ; il n’est pas requis pour cette première évolution.

## Validation

camera_scroll_test.gd vérifie la zone centrale, le déplacement réel par Input, le sens du décor, l’arrêt de la caméra, les quatre limites du monde, le HUD fixe, les apparitions après décalage sur les deux axes, les limites de trajet stables, une collision projectile/ennemi dans une vue décalée, les nettoyages et le retour initial après Game Over / Rejouer. Les tests utilisent des sauvegardes isolées via run_tests.sh.
