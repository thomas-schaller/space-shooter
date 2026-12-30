# Space Shooter

Prototype pédagogique de shoot ’em up spatial 2D sous Godot 4, en GDScript typé.

## Démarrage

Importer `project.godot` dans Godot puis lancer avec F5. La scène initiale permet de déplacer le vaisseau et tirer. Des ennemis traversent désormais l’écran de haut en bas toutes les deux secondes, et sont détruits lorsqu’un projectile les touche. Le joueur démarre avec 100 PV, perd 20 PV par collision avec un ennemi et disparaît à 0 PV. La jauge de vie et le redémarrage seront ajoutés aux étapes suivantes.

## Commandes

- Clavier : flèches directionnelles ou ZQSD (AZERTY) / WASD (QWERTY).
- Manette : stick gauche ou croix directionnelle.

- Tir : Espace ou bouton sud de la manette (A / Croix), maintien pour tir continu.

Le vaisseau reste orienté vers le haut et ne peut pas sortir de l'écran.

## Test automatisé

Après avoir importé le projet dans Godot :

```bash
godot --headless --path . --script res://tests/player_movement_test.gd
godot --headless --path . --script res://tests/player_shooting_test.gd
godot --headless --path . --script res://tests/enemy_spawn_test.gd
godot --headless --path . --script res://tests/projectile_collision_test.gd
godot --headless --path . --script res://tests/player_health_test.gd
```

## Objectif

Apprendre Godot progressivement : déplacement clavier/manette, tirs, ennemis, collisions, vie et bonus de soin. Voir [le backlog](docs/prototype.md).

Le scénario, les armes multiples, le deuxième joueur et le réseau sont hors périmètre initial.
