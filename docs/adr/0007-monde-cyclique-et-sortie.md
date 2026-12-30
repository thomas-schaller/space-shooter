# ADR-0007 — Passage horizontal cyclique et sortie du monde

Date : 2026-12-30
Statut : accepté ; remplace les décisions de l’ADR-0006 concernant les limites horizontales du joueur et la sortie des ennemis.
Suivi : [ticket #13](https://github.com/thomas-schaller/space-shooter/issues/13)

## Contexte

L’utilisateur précise que la pénalité doit correspondre à la sortie de toute la zone accessible au joueur, et souhaite franchir les limites gauche/droite pour apparaître de l’autre côté. La ligne de sortie d’un ennemi était jusqu’ici le bas de sa vue d’apparition.

## Décision

Game fournit world_bounds à chaque ennemi avant son entrée dans l’arbre. Enemy utilise le bas de ce rectangle comme exit_y, y compris après spawn_at_top. Un ennemi est échappé uniquement lorsque son bord supérieur est strictement sous cette limite ; queue_free et la garde existante garantissent une seule pénalité. Sortir du champ de caméra ne suffit plus. L’ennemi reste dans le monde, poursuit son mouvement et peut être retrouvé en descendant. Une instance autonome d’Enemy sans limites configurées utilise le viewport comme repli.

Le joueur reste borné verticalement, mais sa position horizontale est ramenée par modulo dans l’intervalle des positions maintenant son sprite entier dans le monde. Le dépassement est conservé : il continue de se déplacer du côté opposé, sans inversion de vitesse ni modification de hauteur. Le même comportement vaut dans les deux sens et pour des dépassements multiples. Le passage est déclenché quand le sprite atteint une limite latérale, plutôt que d’attendre sa disparition complète.

Player émet horizontal_wrapped(offset) avec la correction de position appliquée. Game connecte ce signal à Camera : elle applique le même saut, ajuste le suivi aux limites et actualise la vue immédiatement. L’interpolation physique du joueur et de la caméra est réinitialisée pour éviter une traversée visuelle du niveau. Le HUD reste dans son CanvasLayer. Le décor ne trace plus de mur sur les côtés, seulement les limites haute et basse.

Les ennemis, projectiles et soins ne bouclent pas horizontalement : seuls les passages du joueur sont demandés. Les soins conservent leur limite de trajet mémorisée à l’apparition ; les projectiles conservent leur limite haute. Les règles de score par destruction et de nettoyage Game Over restent identiques.

## Conséquences

La caméra peut changer instantanément de côté lors d’un passage ; elle ne défile pas à travers tout le monde. Le monde n’est pas rendu deux fois à la jointure : il s’agit d’un passage avec repositionnement, sans duplication des sprites ni collisions entre deux copies. Les ennemis survivent plus longtemps hors champ et les pénalités arrivent à la sortie basse du monde. Les tests de score et de sortie utilisent désormais le monde comme référence.

## Alternatives

Une topologie visuellement continue avec duplication du décor et des entités à la jointure demanderait de gérer aussi les collisions et les tirs entre copies. Un retour à une position fixe de l’autre côté perdrait le dépassement du mouvement et pourrait modifier la vitesse perçue. Le modulo et le saut explicite de caméra sont retenus.

## Validation

world_wrap_test.gd vérifie les passages dans les deux sens par entrées réelles, la conservation de la hauteur et du dépassement, les limites verticales, la caméra repositionnée, le HUD fixe, l’absence d’effet sur les PV et le score. Il vérifie qu’un ennemi hors champ reste actif et ne coûte aucun point, puis qu’une sortie complète du monde retire exactement 50 points une seule fois.

Validation F5 à effectuer : maintenir gauche puis droite jusqu’au passage, vérifier la caméra et poursuivre déplacement/tir ; suivre un ennemi en descendant et vérifier que la pénalité survient seulement au bas de la zone jouable.
