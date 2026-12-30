# ADR-0004 — Fin de partie et redémarrage par rechargement

Date : 2026-12-30
Statut : accepté
Suivi : [ticket #8](https://github.com/thomas-schaller/space-shooter/issues/8)

## Contexte

Player émet died après health_changed(0, max_health), puis se supprime en différé. Game possède les timers et les entités dynamiques de la partie. Le HUD doit rester utilisable après la mort. Les ennemis et bonus continuaient auparavant d’apparaître.

## Décision

Game connecte Player.died et possède deux indicateurs : game_over et restarting. Le premier passage en Game Over arrête les timers EnemySpawnTimer et HealthPickupSpawnTimer, désactive le traitement physique et demande la suppression de tous les enfants Node2D directs de Game (joueur, ennemis, projectiles et bonus). Les gestionnaires d’apparition ignorent aussi les callbacks après la fin de partie. Le terrain est vidé ; le HUD conserve zéro PV et affiche un panneau centré Game Over avec Rejouer.

Le HUD reste actif sans pause globale de SceneTree. Son bouton reçoit le focus en différé et émet restart_requested ; il ne connaît pas la scène Game. L’action ui_accept est explicitement configurée pour Entrée, Entrée numérique, Espace et le bouton sud de la manette (A / Croix). Le clic souris fonctionne aussi.

Game ignore toute demande de redémarrage pendant le jeu ou lorsqu’un rechargement est déjà demandé. Il appelle reload_current_scene en différé, hors des callbacks physiques et GUI. La nouvelle scène recrée joueur, HUD, timers et connexions à partir des valeurs de la scène. Si le rechargement échoue, l’erreur est signalée et une nouvelle tentative reste possible.

## Conséquences

Les PV, positions, timers, entités et connexions sont réinitialisés ensemble, sans état global à nettoyer. Le contrat suppose que Game est la scène courante lancée avec F5 et que les enfants Node2D directs sont les entités de la partie ; l’ajout futur de décor persistant devra faire évoluer cette sélection. Les timers retrouvent leur intervalle complet (2 s et 10 s). Les réglages modifiés uniquement en mémoire pendant la partie ne sont pas conservés.

## Alternatives

Réinitialiser les nœuds existants exigerait de restaurer explicitement chaque état (cadence de tir, PV, entités, timers, HUD et connexions). Mettre SceneTree en pause demanderait des modes de traitement spécifiques pour le menu et un nettoyage supplémentaire au redémarrage. Le rechargement est retenu pour la taille actuelle du prototype.

## Validation

Le test game_over_test.gd provoque une mort par collision réelle, vérifie les timers arrêtés, le terrain nettoyé, les callbacks d’apparition ignorés, le HUD à zéro et le focus du bouton. Il enchaîne trois redémarrages (événements clavier et manette injectés, puis double demande), contrôle la libération des anciennes scènes, les PV, les intervalles des timers et l’absence de connexions dupliquées.

Les événements injectés ne remplacent pas un essai sur manette physique. Validation F5 à effectuer : mourir, vérifier le panneau et l’arrêt des apparitions, rejouer avec Entrée / Espace, clic et bouton sud, puis répéter plusieurs parties.
