# ADR-0010 — Tirs ennemis

Date : 2026-12-31
Statut : Accepté

## Décision
Chaque ennemi visible tire verticalement vers le bas toutes les deux secondes. Projectile rouge, vitesse 350 px/s, dégâts 10 PV, couche physique 5 et masque joueur uniquement. Aucun tir hors écran, aucune collision entre projectiles, aucune invulnérabilité ajoutée. Utiliser Marker2D, Timer et take_damage(). Nettoyer les projectiles au Game Over. Aucun changement de score.

## Conséquences
Scène indépendante, sans abstraction commune des armes. Les projectiles expirent après 10 secondes pour borner leur durée de vie.
