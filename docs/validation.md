# Validation du prototype V0.1

Date : 2026-12-30
Moteur : Godot 4.8 stable Mono, Linux.
État : validation automatisée réussie ; validation finale matérielle et visuelle partielle.

## Contrôles automatisés

Commande reproductible : `bash tests/run_tests.sh`.

Les onze suites passent : déplacement et bindings ; tir et nettoyage ; apparitions ennemies ; collisions et impacts simultanés ; dégâts et mort ; HUD de vie ; soins ; score et persistance ; Game Over et redémarrage ; défilement de caméra et espace de jeu étendu ; passage horizontal et sortie des ennemis au bas du monde.

La suite de cycle enchaîne trois redémarrages réels et vérifie la suppression des anciennes scènes, les PV, les timers, les connexions et le record conservé. Elle injecte des événements Entrée et bouton sud de manette dans le GUI. Deux processus supplémentaires écrivent puis relisent un record de 12345 dans le dossier utilisateur de test. Les sauvegardes sont isolées avec XDG_DATA_HOME ; les fichiers temporaires sont supprimés à la fin.

`git diff --check` ne signale pas de problème d’espacement.

## Essais confirmés par l’utilisateur

Dans le chat, l’utilisateur a confirmé le fonctionnement des collisions, de la jauge de vie, des soins, du Game Over, du redémarrage et du score. Le modèle de manette et les périphériques utilisés n’ont pas été précisés ; ces confirmations ne valident pas tous les matériels ni toutes les dispositions clavier.

## Contrôles restant à effectuer avec F5

- Le score a été essayé et confirmé fonctionnel par l’utilisateur. Confirmer spécifiquement la persistance du record après fermeture et relance.
- Atteindre un record, subir une pénalité : le record reste au maximum atteint. Rejouer : score zéro, record conservé. Fermer puis relancer Godot : record conservé.
- Jouer en AZERTY et QWERTY : déplacements dans huit directions, bords, arrêt au relâchement et tir continu.
- Tester une manette physique : stick, croix, tir et Rejouer. Noter le modèle et la plateforme.
- Vérifier la lisibilité à la fenêtre initiale et après redimensionnement, notamment le panneau final et le compteur de record.
- Jouer plusieurs parties pour évaluer la difficulté et la fréquence des soins. Les paramètres restent provisoires ; aucun équilibrage subjectif n’est déclaré validé par les tests.

## Limites et suivi

Le ticket #9 reste ouvert tant que ces essais ne sont pas confirmés. La version v0.1.0 a été fusionnée et taguée. L’évolution de caméra du ticket #12 est implémentée localement et reste à essayer visuellement avant publication. Le score est suivi dans le ticket #10 et les décisions dans ADR-0005.

## Validation de la caméra (évolution après v0.1.0)

La dixième suite teste le suivi par entrée de déplacement, la zone sans défilement, les quatre limites, le sens du décor, le HUD fixe, les apparitions après décalage, le score par collision et la réinitialisation de caméra. Les limites de sortie restent indépendantes des mouvements de caméra.

Essai F5 restant : sensation de défilement, repérage des limites, tirs et soins après déplacement, manette et redimensionnement. Le seuil et la taille du monde restent ajustables dans l’inspecteur.

## Validation des passages horizontaux et pénalités

world_wrap_test.gd ajoute les entrées réelles gauche/droite à la jointure, le repositionnement de caméra, le dépassement par modulo, les limites verticales et le HUD fixe. Il vérifie aussi qu’un ennemi situé sous le champ de caméra survit sans perte de points avant de sortir complètement du monde, puis retire les points une seule fois. L’essai visuel du passage et de la nouvelle limite de pénalité reste à effectuer (#13).

## Continuité horizontale (remplace le saut de bord)

La suite world_wrap_test.gd teste désormais le déplacement continu au-delà de plusieurs anciennes largeurs du monde, en vérifiant chaque pas physique du joueur et de la caméra dans les deux sens. La couverture du décor répété et son nombre borné de tuiles sont contrôlés, ainsi que les limites verticales et la pénalité basse. Onze suites passent. Essai visuel du défilement sans transition à effectuer dans le cadre du ticket #14.

## Validation utilisateur avant publication

L’utilisateur a confirmé le fonctionnement du déplacement horizontal continu sans transition, ainsi que la perte de points à la sortie basse de la zone jouable. La publication sur GitHub est autorisée. Les essais matériels détaillés et l’équilibrage restent suivis dans #9.

## Coopération locale — ADR-0012

Godot 4.8 headless : exécuter `bash tests/run_tests.sh`. La suite `local_coop_test.gd` couvre les commandes indépendantes (clavier et affectation logique des manettes), la persistance des touches, les deux vues partageant le World2D, l'hystérésis, la séparation sur les deux axes, les flèches partenaire, le score, les paramètres de réanimation, la fin de partie et le redémarrage coopératif.

Recette manuelle restant à réaliser : démarrage par le menu, clavier partagé AZERTY et QWERTY, modification puis relance, clavier/manette et deux manettes physiques, écran partagé et séparé à différentes tailles, étoiles et triangles rouges dans chaque vue, flèche orange du partenaire neutralisé, sauvetage sous le feu, reprise puis Game Over. Aucun essai visuel ou matériel n'est déclaré validé par les contrôles headless.


### Ordre spatial des vues coopératives

Contrôler la séparation avec J1 à gauche puis J2 à gauche ; conserver une distance verticale suffisante et croiser les vaisseaux horizontalement : les vues et leurs HUD doivent échanger de côté. À X égal, le dernier ordre doit rester stable. Rapprocher les joueurs pour fusionner, puis les écarter dans l'ordre inverse. Vérifier la ligne de séparation, les flèches de partenaire et l'apparition de soins dans la vue du joueur correspondant. La suite `local_coop_test.gd` couvre ces règles en headless ; la recette graphique reste à faire.
