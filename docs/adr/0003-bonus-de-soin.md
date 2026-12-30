# ADR-0003 — Bonus de soin et propriété des PV

Date : 2026-12-30
Statut : accepté
Suivi : [ticket #7](https://github.com/thomas-schaller/space-shooter/issues/7)

## Contexte

Le joueur possède déjà les règles de dégâts et émet health_changed pour piloter le HUD. L’étape 8 ajoute un bonus de 25 PV toutes les dix secondes. Les objets sont supprimés en différé par Godot, ce qui impose de protéger les ramassages multiples.

## Décision

Créer HealthPickup comme scène Area2D autonome sur la couche 4 (valeur binaire 8), détectant uniquement la couche Player via body_entered. Le bonus n’est pas monitorable par les autres Area2D. Game orchestre les apparitions avec un Timer physique de dix secondes. Le bonus choisit une abscisse aléatoire bornée, descend à 120 px/s et se supprime une fois entièrement sorti du viewport. La fréquence, la vitesse et la quantité de soin sont configurables dans l’inspecteur.

Player.heal(amount) reste propriétaire de la mutation des PV : ignorer une quantité négative ou nulle, un joueur mort ou en attente de suppression ; plafonner à max_health ; émettre health_changed uniquement si les PV changent. Le HUD existant reçoit donc les soins sans modification.

Un contact avec un joueur vivant consomme le bonus, même à pleine vie. Le bonus appelle queue_free avant heal ; les gardes de suppression empêchent un double ramassage. Aucun bonus ne ressuscite le joueur. Si un dégât mortel et un soin surviennent dans le même pas physique, l’ordre des événements décide : le soin ne peut agir après la mort.

## Conséquences

Les règles de PV ne sont pas dupliquées dans les objets ni dans le HUD. Deux bonus distincts peuvent soigner pendant le même pas, chacun dans la limite du maximum. À pleine vie, le ramassage ne déclenche pas de faux changement de PV. Les timers continuent après la mort, comme celui des ennemis ; leur arrêt sera traité ensemble avec le Game Over à l’étape 9.

## Alternatives

Laisser un bonus au sol à pleine vie exigerait de gérer un joueur restant dans la zone après avoir subi des dégâts, car body_entered ne se répète pas. La consommation immédiate garde un contrat simple. Un système générique de bonus ou un spawner partagé n’est pas nécessaire pour deux types d’entités à ce stade.

## Validation

health_pickup_test.gd couvre le timer et sa répétition, les positions aléatoires, la vitesse, le nettoyage, le ramassage physique, les soins simultanés, le plafond configurable, le montant configurable, le HUD, les collisions ignorées, la suppression différée et l’absence de résurrection.

Validation visuelle à effectuer avec F5 : après avoir perdu des PV, récupérer la boîte verte à croix blanche ; vérifier un gain de 25 PV et le plafond. À pleine vie, vérifier sa disparition sans changement du compteur.
