# ADR-0002 — HUD piloté par les signaux du joueur

Date : 2026-12-30
Statut : accepté
Suivi : [ticket #6](https://github.com/thomas-schaller/space-shooter/issues/6)

## Contexte

Player initialise ses PV dans _ready et émet health_changed lors des dégâts. Le signal initial n’est pas émis. Le joueur est supprimé à sa mort, tandis que le HUD doit continuer d’afficher zéro.

## Décision

Extraire HUD dans une scène CanvasLayer, avec une ProgressBar et un compteur numérique. Le HUD expose update_health(current_health, maximum_health) et ne conserve aucune référence au joueur.

Game est le point de composition : dans son _ready, après celui de ses enfants, il connecte Player.health_changed à HUD.update_health et transmet explicitement les PV initiaux. Player ne connaît pas le HUD. Aucune lecture des PV à chaque frame et aucun singleton ne sont nécessaires.

## Conséquences

Le maximum configurable est respecté dès l’affichage initial. La dernière émission à zéro met à jour le HUD avant la suppression du joueur. Les futurs soins utiliseront le même signal. Si le joueur est remplacé sans rechargement de Game, Game devra reconnecter et initialiser la nouvelle instance. Le cycle de partie reste à définir à l’étape 9.

## Alternatives

Une recherche du joueur depuis le HUD ou une scrutation dans _process imposerait un lien au chemin et au cycle de vie du joueur. Un bus global ajouterait un état partagé inutile à ce stade.

## Validation

Le test d’intégration hud_health_test.gd instancie Game avec deux maxima, contrôle l’affichage initial, les dégâts et l’affichage zéro après suppression du joueur. La lisibilité et les périphériques restent à valider avec F5.
