# Validation du prototype V0.1

Date : 2026-12-30
Moteur : Godot 4.8 stable Mono, Linux.
État : validation automatisée réussie ; validation finale matérielle et visuelle partielle.

## Contrôles automatisés

Commande reproductible : `bash tests/run_tests.sh`.

Les neuf suites passent : déplacement et bindings ; tir et nettoyage ; apparitions ennemies ; collisions et impacts simultanés ; dégâts et mort ; HUD de vie ; soins ; score et persistance ; Game Over et redémarrage.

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

Le ticket #9 reste ouvert tant que ces essais ne sont pas confirmés. La publication du code sur une branche GitHub est autorisée par l’utilisateur ; la fusion reste à effectuer. Le score est suivi dans le ticket #10 et les décisions dans ADR-0005.
