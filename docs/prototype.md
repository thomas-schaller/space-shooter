# Prototype V0.1

## Backlog progressif

- [x] Initialiser la configuration et une scène statique.
- [x] Créer Player.tscn avec CharacterBody2D et Sprite2D ; configurer InputMap clavier et manette ; déplacement borné à l'écran.
- [x] Créer Projectile.tscn ; instancier au niveau du Marker2D ; cadence et nettoyage hors écran.
- [x] Créer Enemy.tscn ; déplacement automatique et apparition périodique.
- [x] Configurer couches et masques ; un impact détruit ennemi et projectile.
- [x] Gérer les PV du joueur ; collision détruit l'ennemi et retire des PV.
- [x] Relier la jauge de vie au signal de changement des PV.
- [x] Créer HealthPickup.tscn ; soin plafonné aux PV maximum.
- [x] Game over et redémarrage.
- [x] Ajouter score et record persistant (extension demandée).
- [ ] Finaliser les essais matériels, la persistance du record après relance et l’équilibrage.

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

## Étape 7 — HUD et jauge de vie

HUD est une scène CanvasLayer indépendante. Game connecte health_changed à update_health et transmet les PV initiaux dans son _ready, après initialisation des enfants. Le HUD affiche une ProgressBar et un compteur numérique en haut à gauche. À la mort, il conserve 0 PV même après suppression du joueur.

Test automatisé : `godot --headless --path . --script res://tests/hud_health_test.gd`.
Validation manuelle à effectuer : F5, vérifier 100/100 au départ, puis 80, 60, 40, 20 et 0 après cinq contacts ; vérifier la lisibilité à différentes tailles de fenêtre.

## Tickets de la suite

- [#6 — HUD et jauge](https://github.com/thomas-schaller/space-shooter/issues/6) : implémenté localement, validation visuelle confirmée par l’utilisateur ; intégration à faire.
- [#7 — Bonus de soin](https://github.com/thomas-schaller/space-shooter/issues/7).
- [#8 — Game Over et redémarrage](https://github.com/thomas-schaller/space-shooter/issues/8).
- [#9 — Validation clavier, manette et équilibrage](https://github.com/thomas-schaller/space-shooter/issues/9).

## Étape 8 — Bonus de soin

Une boîte verte à croix blanche apparaît toutes les dix secondes à une abscisse aléatoire, descend à 120 px/s et disparaît hors écran. Le joueur la consomme au contact et récupère 25 PV, plafonnés à son maximum. Le bonus est consommé même à pleine vie ; un joueur mort ne peut pas le récupérer. Les projectiles et ennemis l’ignorent. Le HUD suit les soins via health_changed.

Décision : [ADR-0003](adr/0003-bonus-de-soin.md). Suivi : [ticket #7](https://github.com/thomas-schaller/space-shooter/issues/7), implémentation locale, intégration et validation visuelle à faire.

Test : `godot --headless --path . --script res://tests/health_pickup_test.gd`.
Validation F5 : perdre des PV, récupérer un bonus et contrôler le gain de 25 PV, puis le plafond au maximum. Vérifier la consommation à pleine vie et la disparition hors écran. Depuis l’étape 9, les apparitions s’arrêtent à la mort.

## Étape 9 — Game Over et redémarrage

À zéro PV, Game arrête les deux timers et supprime les entités de la partie. Le HUD conserve zéro et affiche un panneau Game Over centré. Rejouer recharge Game avec 100 PV, les timers réinitialisés et un terrain vide. Le bouton reçoit le focus et accepte Entrée, Entrée numérique, Espace, le bouton sud de la manette (A / Croix) et le clic.

Décision : [ADR-0004](adr/0004-cycle-de-partie.md). Suivi : [ticket #8](https://github.com/thomas-schaller/space-shooter/issues/8), implémentation locale, intégration et validation visuelle à faire. Les soins de l’étape 8 ont été essayés et confirmés fonctionnels par l’utilisateur.

Test : `godot --headless --path . --script res://tests/game_over_test.gd`.
Validation F5 : mourir, contrôler le panneau et l’absence de nouvelles entités, rejouer au clavier, à la souris puis à la manette, vérifier 100 PV et répéter plusieurs parties. La validation matérielle de la manette reste à effectuer.

## Score et record

Extension demandée après validation utilisateur du Game Over et du redémarrage : +100 points par ennemi détruit par un tir, −50 par ennemi entièrement sorti par le bas, minimum zéro. Aucun point lors d’un contact joueur ou du nettoyage Game Over. Le record représente le maximum atteint et persiste entre sessions ; le score courant repart de zéro à chaque partie.

Suivi : [ticket #10](https://github.com/thomas-schaller/space-shooter/issues/10). Décision : [ADR-0005](adr/0005-score-et-record.md).

## Validation finale

Exécuter `bash tests/run_tests.sh` pour toutes les suites et la vérification interprocessus du record, sans toucher aux données personnelles. Voir [le bilan](validation.md) pour les résultats et les essais manuels restant ouverts dans le ticket #9.

Le score a été essayé et confirmé fonctionnel par l’utilisateur avant publication sur GitHub.

## Évolution après v0.1.0 — Caméra aux bords

Implémentation locale : monde de 2560 × 1440, fond étoilé, défilement lorsque le vaisseau atteint les marges de 20 % de la vue, HUD fixe et limites du monde. Les apparitions utilisent la vue en coordonnées monde. Les lignes de sortie des entités sont fixées à leur création pour que la caméra ne génère pas de fausses sorties. Caméra et décor survivent au Game Over et sont réinitialisés à Rejouer.

Suivi : [ticket #12](https://github.com/thomas-schaller/space-shooter/issues/12). Décision : [ADR-0006](adr/0006-camera-et-espace-de-jeu.md).

Validation F5 : se déplacer vers les quatre bords, observer le défilement des étoiles en sens inverse et l’arrêt aux limites ; revenir en arrière, tirer et récupérer un soin après déplacement ; vérifier HUD fixe, score et redémarrage. Vérifier également le défilement à la manette et après redimensionnement de la fenêtre.

## Précision du déplacement — Passage horizontal et pénalités

La correction du [ticket #13](https://github.com/thomas-schaller/space-shooter/issues/13) remplace deux règles de l’évolution caméra : un ennemi ne retire des points qu’après sortie complète du bas de world_bounds, et le vaisseau franchissant une limite latérale réapparaît de l’autre côté. La caméra saute avec lui, le HUD reste fixe et seules les limites haute/basse bloquent encore le joueur. Les soins gardent leur trajet précédent.

Décision : [ADR-0007](adr/0007-monde-cyclique-et-sortie.md). Test : `world_wrap_test.gd`. Essai F5 : maintenir gauche/droite, vérifier le retour opposé et le suivi de caméra, puis suivre un ennemi au bas du monde pour contrôler la pénalité.

## Précision suivante — Continuité horizontale

L’utilisateur demande un déplacement sans transition, plutôt qu’une réapparition sur le bord opposé. Le [ticket #14](https://github.com/thomas-schaller/space-shooter/issues/14) remplace donc le modulo horizontal du ticket #13 : coordonnées X libres pour joueur et caméra, fond étoilé répété dans les deux sens, limites verticales et pénalité basse inchangées. Décision : [ADR-0008](adr/0008-defilement-horizontal-continu.md).

Validation F5 : maintenir gauche plusieurs dizaines de secondes puis inverser à droite, vérifier l’absence de saut du vaisseau, de la caméra et du décor. Tester tirs, soins, Game Over et Rejouer après ce déplacement.

Le déplacement continu et la nouvelle limite de pénalité ont été essayés et confirmés fonctionnels par l’utilisateur avant publication.

## v0.3.0 — Coopération locale

[ADR-0012](adr/0012-cooperation.md) : menu, commandes distinctes et persistantes, deux joueurs dans un seul monde, partage du score, réanimation et séparation verticale dynamique. Le réseau est une évolution ultérieure ; les armes multiples restent hors périmètre de cette livraison. Recette : [validation](validation.md).
