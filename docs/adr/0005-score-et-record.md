# ADR-0005 — Score de partie et record local

Date : 2026-12-30
Statut : accepté
Suivi : [ticket #10](https://github.com/thomas-schaller/space-shooter/issues/10)

## Contexte

Le joueur demande un score qui augmente quand un ennemi est détruit et diminue lorsqu’il traverse l’écran, ainsi qu’un high score. Les suppressions ont aussi lieu lors d’un contact joueur et du nettoyage de fin de partie : elles ne représentent pas des victoires.

## Décision

Enemy expose destroyed et escaped. Le projectile appelle Enemy.destroy(), qui met l’ennemi en attente de suppression avant d’émettre destroyed. Une sortie complète par le bas émet escaped une seule fois. La collision joueur et le nettoyage utilisent queue_free sans émettre ces signaux. Les gardes existantes empêchent le double comptage pendant les collisions simultanées.

Game connecte ces signaux à l’apparition et possède score et high_score. Les valeurs initiales retenues sont +100 par destruction par un tir, −50 par sortie et minimum zéro ; gain et pénalité sont configurables dans l’inspecteur. Aucun changement de score n’est accepté après Game Over. Le HUD reçoit une mise à jour explicite et affiche le score et le record pendant le jeu et dans le panneau final.

Le record correspond au meilleur score atteint, même si des pénalités réduisent ensuite le score final. Un nouveau record est sauvegardé immédiatement dans user://high_score.cfg par HighScoreStore (RefCounted), via ConfigFile, écriture temporaire puis renommage dans le même dossier. Un fichier absent, illisible ou une valeur invalide donne zéro. Une erreur d’écriture est signalée sans interrompre le jeu ; le record reste affiché en mémoire. Le chemin est configurable pour isoler les tests. Le redémarrage remet le score à zéro et recharge le record depuis le disque.

## Conséquences

Les règles de points sont centralisées et indépendantes du HUD. Le record reste local au profil système, sans compte ni classement distant. Il est modifiable par l’utilisateur et ne constitue pas un classement compétitif vérifié. Le rechargement de scène n’exige aucun singleton. Une sauvegarde a lieu à chaque nouveau maximum ; le volume est acceptable pour ce prototype.

## Alternatives

Compter les suppressions via tree_exited confondrait destruction, collision, sortie et nettoyage. Sauvegarder uniquement à la mort perdrait le record en cas de fermeture anticipée. Un service distant ajouterait des dépendances sans répondre à un besoin actuel.

## Validation

score_test.gd couvre les impacts simultanés, pénalités, minimum, valeurs configurables, HUD, Game Over, fichier absent ou invalide, erreur de sauvegarde et relecture depuis une nouvelle scène. Le test de cycle vérifie aussi le score et le record après rechargement réel. Deux processus Godot distincts vérifient la persistance dans user:// ; run_tests.sh isole les données du profil via XDG_DATA_HOME.
