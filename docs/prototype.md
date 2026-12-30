# Prototype V0.1

## Backlog progressif

- [x] Initialiser la configuration et une scène statique.
- [x] Créer Player.tscn avec CharacterBody2D et Sprite2D ; configurer InputMap clavier et manette ; déplacement borné à l'écran.
- [x] Créer Projectile.tscn ; instancier au niveau du Marker2D ; cadence et nettoyage hors écran.
- [x] Créer Enemy.tscn ; déplacement automatique et apparition périodique.
- [x] Configurer couches et masques ; un impact détruit ennemi et projectile.
- [x] Gérer les PV du joueur ; collision détruit l'ennemi et retire des PV.
- [ ] Relier la jauge de vie au signal de changement des PV.
- [ ] Créer HealthPickup.tscn ; soin plafonné aux PV maximum.
- [ ] Game over et redémarrage.
- [ ] Tester clavier, manette et équilibrage.

## Valeurs provisoires

Vitesse joueur 375 px/s, projectile 700 px/s, ennemi 150 px/s. Tir toutes les 0,2 s, ennemi toutes les 2 s. Vie 100 PV, dégâts 20 PV, soin 25 PV, bonus toutes les 10 s.

## Architecture cible

Scènes indépendantes Player, Enemy, Projectile, HealthPickup et HUD, assemblées dans Game. Scripts GDScript typés à côté des scènes. Pas de framework ni d'architecture hexagonale imposée. Les dossiers seront créés au fur et à mesure.

Couches physiques prévues : 1 Player, 2 Enemy, 3 PlayerProjectile, 4 HealthPickup. Les masques seront configurés lors des étapes de collision.

## Validation

Chaque étape doit être exécutable avec F5. Vérifier les comportements attendus avant de passer à la suivante. Aucun tir ennemi, bonus d'arme, scénario, deuxième joueur ou réseau dans cette version.

## Étape 2 — Déplacement

- Une scène Player réutilisable avec un CharacterBody2D, un Sprite2D et un CollisionShape2D.
- Les actions InputMap regroupent clavier et manette. Les flèches et les touches physiques WASD (ZQSD sur AZERTY) sont reconnues.
- Input.get_vector limite la longueur du vecteur à 1 : les diagonales ne sont pas plus rapides.
- Le déplacement utilise la vitesse en pixels par seconde et move_and_slide dans _physics_process.
- Le sprite entier reste dans la zone visible ; le vaisseau garde son orientation vers le haut. Les tirs de la prochaine étape seront orientés selon cette direction.

Validation manuelle : F5, mouvements dans les huit directions, arrêt au relâchement, quatre bords de la fenêtre, stick analogique et croix directionnelle.

## Étape 3 — Tir

Maintenir Espace ou le bouton sud de la manette pour tirer. Marker2D indique le point de départ ; Timer limite la cadence. Les projectiles sont des Area2D indépendantes du joueur, déplacées vers le haut et supprimées hors écran. Les collisions avec les ennemis restent hors périmètre.

## Étape 4 — Apparition et déplacement des ennemis

- La scène Enemy est une Area2D indépendante, avec un visuel rouge provisoire orienté vers le bas et une forme de collision sur la couche 2.
- EnemySpawnTimer, dans Game, démarre automatiquement et émet timeout toutes les 2 secondes. Game instancie un ennemi par signal.
- Chaque ennemi apparaît juste au-dessus de l’écran, à une abscisse aléatoire comprise dans les limites visibles en tenant compte de sa largeur.
- Les ennemis descendent à 150 px/s en utilisant delta et sont supprimés lorsqu’ils ont entièrement dépassé le bas de l’écran.
- La vitesse se règle sur Enemy et la fréquence sur EnemySpawnTimer, dans l’inspecteur. Aucun tir ennemi, impact ni dégât n’est encore géré.

Validation manuelle : F5, vérifier des apparitions régulières à des abscisses variées, la descente verticale et les suppressions en bas. Vérifier également que le déplacement et les tirs du joueur restent fonctionnels.

Test automatisé : `godot --headless --path . --script res://tests/enemy_spawn_test.gd`.

## Étape 5 — Collisions entre projectiles et ennemis

| Entité | Couche (numéro) | Masque |
|---|---|---|
| Player | 1 | Aucun |
| Enemy | 2 | Aucun |
| PlayerProjectile | 3 | Enemy (2) |
| HealthPickup (réservée) | 4 | Non défini |

Les couches sont nommées dans project.godot. Une Area2D Projectile surveille uniquement la couche Enemy et reçoit le signal area_entered. Elle détruit l'ennemi et elle-même via queue_free(). Si plusieurs signaux surviennent pendant le même pas physique, les gardes is_queued_for_deletion() empêchent qu'un projectile détruise plusieurs ennemis ou qu'un ennemi déjà détruit consomme un autre projectile.

Les ennemis n'effectuent pas de détection à cette étape ; ils restent détectables par les projectiles. Les projectiles ne sont pas eux-mêmes détectables par les Area2D. Le joueur ne peut pas être touché par ses propres tirs et les ennemis peuvent se croiser sans effet. Aucun dégât au joueur, score, explosion ou effet sonore n'est encore géré.

Validation manuelle : F5, viser un ennemi et vérifier sa disparition ainsi que celle du projectile. Les ennemis non touchés poursuivent leur descente.

Test automatisé : `godot --headless --path . --script res://tests/projectile_collision_test.gd`.

## Étape 6 — Points de vie et dégâts de collision

- Player commence avec max_health (100 PV par défaut). take_damage(amount) ignore les dégâts négatifs ou nuls et borne les PV à zéro.
- Enemy détecte les CharacterBody2D de la couche Player via body_entered. Un contact avec le joueur détruit l'ennemi et retire contact_damage PV (20 par défaut). Les ennemis se traversent toujours entre eux.
- Un ennemi déjà en attente de suppression ne peut plus infliger de dégâts. Si un impact de projectile et une collision avec le joueur interviennent pendant le même pas physique, le premier événement traité consomme l'ennemi.
- Aucune invulnérabilité temporaire : chaque ennemi distinct peut infliger ses propres dégâts, même pendant le même pas physique.
- Le signal health_changed(current_health, maximum_health) est émis à chaque changement effectif. La future HUD pourra lire health et max_health à son initialisation, puis s'abonner à ce signal.
- À zéro PV, le signal died est émis une seule fois et le joueur est supprimé. Les ennemis continuent d'apparaître jusqu'à l'implémentation du game over (étape 9).
- max_health et contact_damage sont configurables dans l'inspecteur. La jauge et les soins ne sont pas encore implémentés.

Validation manuelle : F5, laisser cinq ennemis toucher le joueur. Chaque ennemi disparaît au contact ; après la cinquième collision, le joueur disparaît. Les PV intermédiaires sont contrôlés par les tests automatisés en attendant la jauge.

Test automatisé : `godot --headless --path . --script res://tests/player_health_test.gd`.
