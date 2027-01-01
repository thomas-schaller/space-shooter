# Space Shooter

Prototype pédagogique de shoot ’em up spatial 2D sous Godot 4, en GDScript typé.

## Démarrage

Importer `project.godot` dans Godot puis lancer avec F5. Le menu initial permet de choisir le mode solo ou coopération locale et de configurer les commandes. En solo, le vaisseau se déplace et tire. Des ennemis traversent désormais l’écran de haut en bas toutes les deux secondes, et sont détruits lorsqu’un projectile les touche. Le joueur démarre avec 100 PV, perd 20 PV par collision avec un ennemi et disparaît à 0 PV. Le HUD affiche les PV dans une jauge et un compteur, mis à jour à chaque dégât. Une boîte de soin verte apparaît toutes les dix secondes : la récupérer rend 25 PV, sans dépasser le maximum. Elle est consommée même à pleine vie. À zéro PV, le panneau Game Over apparaît et les apparitions s’arrêtent. Rejouer démarre une nouvelle partie à 100 PV.

## Commandes

- Clavier : flèches directionnelles ou ZQSD (AZERTY) / WASD (QWERTY).
- Manette : stick gauche ou croix directionnelle.

- Tir : Espace ou bouton sud de la manette (A / Croix), maintien pour tir continu.
- Rejouer après Game Over : Entrée, Entrée numérique, Espace, bouton sud de la manette ou clic sur Rejouer.

Le vaisseau reste orienté vers le haut. Il évolue dans une bande de 1440 unités de hauteur, illimitée horizontalement, plus grande que la vue. Lorsqu’il atteint les 20 % extérieurs de l’écran, la caméra accompagne son déplacement : le fond étoilé défile en sens inverse et le HUD reste fixe. En haut et en bas, le vaisseau et la caméra restent bornés. À gauche et à droite, le déplacement se poursuit sans limite ni téléportation ; le décor étoilé se répète et la caméra suit sans transition.

Les ennemis apparaissent au bord supérieur du monde ; les soins apparaissent au-dessus de la vue courante. Les ennemis ne coûtent des points qu’une fois entièrement sortis par le bas de toute la zone jouable, même s’ils ont déjà quitté la vue. Les soins conservent leur ligne de sortie d’apparition ; déplacer la caméra ne provoque pas de pénalité à lui seul. La hauteur et la largeur du motif étoilé se règlent dans `Game.world_size`, le seuil dans `Camera.edge_margin`.

## Score

Détruire un ennemi par un tir rapporte 100 points. Un ennemi entièrement sorti par le bas de la zone accessible au joueur retire 50 points, sans descendre sous zéro. Un contact avec le joueur ne rapporte pas de points. Le HUD et le Game Over affichent le score et le meilleur score atteint.

Le record est conservé entre les sessions dans `user://high_score.cfg` (dossier de données utilisateur Godot), et ne baisse pas si le score courant diminue. Rejouer remet le score à zéro en conservant le record.

## Test automatisé

Exécuter toutes les suites, avec des sauvegardes isolées du record personnel :

```bash
bash tests/run_tests.sh
```

Après avoir importé le projet dans Godot, les suites peuvent aussi être lancées individuellement :

```bash
godot --headless --path . --script res://tests/player_movement_test.gd
godot --headless --path . --script res://tests/player_shooting_test.gd
godot --headless --path . --script res://tests/enemy_spawn_test.gd
godot --headless --path . --script res://tests/projectile_collision_test.gd
godot --headless --path . --script res://tests/player_health_test.gd
godot --headless --path . --script res://tests/hud_health_test.gd
godot --headless --path . --script res://tests/health_pickup_test.gd
godot --headless --path . --script res://tests/game_over_test.gd
godot --headless --path . --script res://tests/score_test.gd
godot --headless --path . --script res://tests/camera_scroll_test.gd
godot --headless --path . --script res://tests/world_wrap_test.gd
```

## Objectif

Apprendre Godot progressivement : déplacement clavier/manette, tirs, ennemis, collisions, vie et bonus de soin. Voir [le backlog](docs/prototype.md).

Le scénario, les armes multiples et le réseau restent hors périmètre de la livraison locale.

## Décisions et suivi

Les décisions sont consignées dans [les ADR](docs/adr/README.md). Les étapes restantes sont suivies par les [tickets GitHub](https://github.com/thomas-schaller/space-shooter/issues).

Le [bilan de validation](docs/validation.md) distingue les contrôles automatisés, les essais utilisateur confirmés et les essais matériels restant à réaliser.


## Coopération locale

Choisir **Coopération locale** dans le menu. Sur un clavier partagé, J1 utilise les positions WASD/ZQSD et Espace, J2 les flèches et Entrée numérique. Cliquer sur une touche dans le menu pour la modifier ; les touches sont sauvegardées dans `user://settings.cfg`. Les manettes connectées au démarrage du menu peuvent être affectées séparément aux joueurs (stick/croix, bouton sud).

Les joueurs partagent le score, mais disposent de PV individuels et d'un record coopératif distinct. Lorsqu'ils s'éloignent, deux vues verticales côte à côte apparaissent ; elles fusionnent au rapprochement. Le joueur le plus à gauche dans le monde occupe la partie gauche de l'écran, indépendamment de son numéro ; les vues changent de côté si les joueurs se croisent en restant séparés. Les triangles rouges indiquent les ennemis hors écran, une flèche J1/J2 indique le partenaire (orange s'il est neutralisé). Pour secourir un partenaire neutralisé, rester à 75 px ou moins pendant 5 secondes : il retrouve 20 PV et 2 secondes d'invulnérabilité. Les dégâts non mortels et le tir du sauveteur n'interrompent pas le sauvetage. Sortir du rayon le réinitialise. Aucun délai maximal ni nombre limité de réanimations. La partie se termine lorsque les deux joueurs sont neutralisés.

Voir [ADR-0012](docs/adr/0012-cooperation.md). Le mode réseau n'est pas implémenté.
