# ADR-0012 — Coopération locale puis réseau

Date : 2027-01-01
Statut : Accepté

## Contexte

Le prototype dispose d'une simulation solo, d'un monde horizontal continu et d'une caméra aux bords. Deux joueurs doivent pouvoir coopérer sans perdre leur autonomie de déplacement. Les claviers AZERTY et QWERTY et les manettes doivent être pris en compte.

## Décision

Solution C : livrer la coopération locale avant le réseau. Une seule simulation, des entrées distinctes par joueur, un seul World2D partagé par les vues. En local, caméra commune lorsque les joueurs sont proches, séparation verticale (deux vues côte à côte) lorsqu'ils s'éloignent, fusion lorsqu'ils se rapprochent. En réseau, chaque joueur dispose d'un écran entier : aucune séparation locale. Le transport réseau est hors périmètre de cette livraison.

Lorsque l'écran est séparé, la vue de gauche appartient toujours au joueur dont le vaisseau a la plus petite coordonnée X dans le monde, et celle de droite à l'autre joueur. Si les vaisseaux se croisent horizontalement alors que la séparation reste active, les vues échangent leur côté sans changer de joueur : caméra, HUD, flèches et soins restent associés à leur propriétaire. À égalité exacte de X, le dernier ordre horizontal est conservé (J1 à gauche par défaut en l'absence d'ordre précédent). Les seuils de séparation/fusion restent inchangés.

Les commandes clavier sont configurables individuellement, y compris le tir, avec persistance et détection de conflits. Les manettes sont affectées à un joueur distinct. Une flèche identifiant le partenaire (J1/J2), de couleur distincte des ennemis, apparaît lorsqu'il est hors écran, sans distance affichée ; si le partenaire est neutralisé, elle devient orange. Les indicateurs ennemis restent rouges et propres à chaque vue.

### Réanimation (paramètres validés)

- À zéro PV en coopération, le vaisseau reste sur place, sans déplacement ni tir.
- Le partenaire vivant le réanime automatiquement en restant à 75 px ou moins pendant 5 secondes consécutives.
- Sortir du rayon remet la progression à zéro. Tirer ou recevoir des dégâts non mortels ne l'interrompt pas (solution A).
- Le joueur réanimé récupère 20 PV et bénéficie de 2 secondes d'invulnérabilité.
- Nombre de réanimations illimité, aucun délai maximal de sauvetage.
- Si les deux joueurs sont neutralisés, Game Over ; en solo, la mort termine toujours la partie.
- L'épave reste la cible de sa propre caméra ; l'autre joueur peut rejoindre sa position. La progression du sauvetage est visible.

### Choix d'implémentation révisables

- 100 PV individuels, score commun, record coop distinct, soins au collecteur vivant ; pas de tirs amis ni blocage entre joueurs.
- Seuils caméra avec hystérésis : séparation à 900 px horizontalement ou lorsque la hauteur utile ne contient plus les deux joueurs ; fusion à 650 px horizontalement et avec marge verticale. Les seuils sont limités par la taille effective de l'écran.
- En coop, génération des ennemis dans la bande habituelle autour d'un joueur vivant choisi alternativement (une seule cadence globale), tirs uniquement dans au moins une vue active. Les soins alternent entre les vues des joueurs vivants. Les règles ADR-0011 de vitesse et de cadence individuelle sont conservées.
- Clavier : positions physiques WASD/ZQSD et Espace pour J1, flèches et Entrée numérique pour J2. Les entrées sont reconfigurables. Manettes : stick/croix et bouton sud, périphérique sélectionnable.

## Alternatives

Écran toujours scindé : perte de surface utile lorsque les joueurs sont proches. Réseau d'abord : complexité de synchronisation avant validation du gameplay. Deux simulations locales : duplication des collisions et du score. Ces alternatives sont écartées.

## Conséquences et validation

Le mode solo reste compatible avec les ADR précédentes ; le cycle de partie ADR-0004 est adapté uniquement en coopération. Tests automatisés : entrées indépendantes, réanimation (rayon, durée, interruption, invulnérabilité, répétition), fin de partie, séparation/fusion, indicateurs, score partagé, et non-régression solo. Recette manuelle : AZERTY/QWERTY, deux manettes, combinaison clavier/manette, lisibilité des deux vues et redémarrage. Le réseau nécessite une décision ultérieure sur l'autorité et la synchronisation.

### Diagnostic des commandes

Le menu avertit des limitations matérielles du clavier partagé (ghosting/rollover). Un mode de test affiche les actions réellement détectées pour chaque joueur avec les affectations courantes, sans lancer de partie. Échap ou le bouton termine le test. Les tests synthétiques vérifient les actions simultanées et leur relâchement ; seul un essai physique peut confirmer les combinaisons supportées par un clavier donné.
