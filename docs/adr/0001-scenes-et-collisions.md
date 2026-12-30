# ADR-0001 — Composition par scènes et collisions

Date : 2026-12-30
Statut : accepté ; documentation rétrospective des étapes 1 à 6.

## Contexte

Le prototype pédagogique utilise Godot 4 et GDScript typé. Chaque étape doit rester exécutable avec F5 et testable sans interface. Les entités ont des cycles de vie distincts.

## Décision

Assembler dans Game des scènes autonomes Player (CharacterBody2D), Enemy et Projectile (Area2D), avec leurs scripts à côté des scènes. Game orchestre les apparitions via Timer ; les entités gèrent mouvement, impacts et nettoyage hors écran. Les projectiles sont enfants de Game pour rester indépendants des mouvements et de la mort du joueur.

Utiliser les couches nommées 1 Player, 2 Enemy, 3 PlayerProjectile ; réserver 4 HealthPickup. Le projectile détecte les ennemis via area_entered, l’ennemi détecte le joueur via body_entered. Les gardes is_queued_for_deletion empêchent une entité consommée de traiter un second impact dans le même pas physique.

Player possède les PV et les règles de dégâts. Il émet health_changed et died ; chaque ennemi distinct inflige des dégâts, sans invulnérabilité temporaire.

## Conséquences

Les responsabilités restent locales et inspectables dans Godot, sans bus global ni framework supplémentaire. L’ordre des événements physiques décide du premier impact lorsqu’un ennemi touche simultanément joueur et projectile. Les tests de collision couvrent cette exclusivité. Les futures fonctionnalités doivent respecter les couches et documenter toute modification du contrat des signaux.

## Alternatives

Un singleton central contenant toutes les règles simplifierait certains accès mais couplerait les entités et compliquerait les tests isolés. Il n’est pas retenu pour ce prototype.
