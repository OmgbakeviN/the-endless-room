THE ENDLESS ROOM | NIVEAU 01 | CHEMINEE & BIBLIOTHEQUE V1.4
=====================================================
Prérequis : Greybox V1.3 (Salon & matériaux) validé.
Extraire le ZIP à la racine du projet Godot, à côté de project.godot,
puis accepter le remplacement. Laisser Godot importer les GLB et JPG.
Ouvrir res://scenes/levels/level_01/level_01_greybox.tscn et jouer F6.

NOUVEAUTÉS V1.3 (rappel)
- 12 modèles GLB originaux low-poly, textures embarquées : canapé
  bordeaux, fauteuil vert olive, deux variantes de coussins, table
  basse en bois, tapis, vase, tasse, journal, télécommande,
  lampadaire laiton/lin et téléphone vintage à cadran.
- 15 instances indépendantes; fauteuils et coussins réutilisent
  leurs ressources. Chaque objet de référence conserve son pivot.
- Murs vert olive, parquet, plafond ivoire, boiseries, plinthes,
  matériaux du couloir et des portes. Lumière chaude locale.
- Les autres zones gardent leurs volumes de travail, avec une
  palette plus chaude. Leur modélisation viendra par étapes.
- Aucune modification de la Safe Room, du joueur, du Loop Manager,
  de la séquence des portes ou des 63 objets de référence.

GAMEPLAY (inchangé)
1. Phase de mémorisation : salle normale; compteur 0/8. La note
   sur la table se lit avec E (viser NOTE); E/Échap pour fermer.
2. Prendre AUCUNE ANOMALIE, ouvrir avec E et franchir la porte
   du bout du couloir. Le premier passage ne donne pas de point.
3. Une anomalie au maximum par boucle (50 % par défaut).
4. Choisir ANOMALIE ou AUCUNE ANOMALIE puis franchir la porte.
5. Bonne réponse +1, erreur retour à 0 et à la salle originale.
6. 8/8 consécutifs : niveau COMPLETE. R réinitialise le prototype.
   Clé et retour à la Safe Room : phase ultérieure.

ANOMALIES VALIDÉES
A01 télécommande manquante; A03 fauteuil gauche manquant
(et sans collision); A22 téléphone rouge; A30 coussin bleu;
A33 fauteuil droit tourné de 180°; A36 vase flottant de 65 cm.
Les anciens volumes de rendu sont masqués, leurs collisions
sont préservées. Les anomalies agissent sur les modèles réels.

COMMANDES
ZQSD/WASD/flèches, souris, E pour porte/note, Échap libère
la souris, clic gauche la recapture, R réinitialise.

VALIDATION AUTOMATIQUE V1.3 (rappel)
Godot 4.7.2, Compatibility, 136 vérifications réussies :
52 spatiales, 41 gameplay, 43 nouveaux tests des modèles et anomalies.
Les tests headless ne valident pas le rendu graphique ou les FPS.
Tester l'ambiance, les proportions et la luminosité dans l'éditeur.

godot --headless --path . --script res://tests/level_01/test_greybox.gd
godot --headless --path . --script res://tests/level_01/test_loop_manager.gd
godot --headless --path . --script res://tests/level_01/test_visual_models.gd

MISE À JOUR V1.4 — CHEMINÉE, BIBLIOTHÈQUE & ANOMALIES
==================================================
Prérequis : patch V1.3 déjà installé. Extraire à la racine.
16 nouveaux modèles GLB avec textures embarquées (29 objets
de référence modernisés, plus 14 livres décoratifs sur l'étagère).
Cheminée en pierre vieillie, foyer en briques, bûches et grille.
Tableau encadré, photo sépia, bougies, buste et horloge.
Bibliothèque en noyer, livres reliés, globe, poupée, boîte,
réveil et gramophone. Les collisions existantes sont conservées.

Catalogue élargi à 16 anomalies au total :
A41 tableau inversé ; A42 photo disparue ; A43 bougie allumée ;
A44 seconde bougie disparue ; A45 horloge retournée ;
A46 trois livres manquants ; A47 livre sortant de l'étagère ;
A48 globe en lévitation devant la bibliothèque ;
A49 poupée tournée de dos ; A50 gramophone disparu.
Les six anomalies de V1.2/V1.3 restent disponibles.
Toujours une anomalie persistante au maximum par passage,
50 % de chances par défaut, sans répétition de la même
anomalie lors de deux tirages d'anomalies successifs.
Les 63 objets de référence et la progression de 0 à 8 restent
inchangés. Les zones TV et décorations murales (hors grand tableau)
restent à finaliser. Pas de changement de l'éclairage général.

Validation : 225 vérifications automatiques sous Godot 4.7.2
(52 + 41 + 43 + 89). Import et tests headless, rendu à vérifier.
Nouveau test :
godot --headless --path . --script res://tests/level_01/test_zone23.gd

MISE À JOUR V1.5 — ESPACE TV & DÉCORATIONS MURALES
=================================================
Prérequis : V1.4 installé. Extraire ce patch à la racine et
accepter les remplacements. Laisser Godot importer les fichiers.
14 nouveaux GLB détaillent 19 objets de référence restants :
meuble TV en noyer, CRT rétro, lampe de table, plante,
calendrier, trois tableaux, miroir vieilli, fenêtres nocturnes,
rideaux, horloge sur pied, appliques et photo de famille.
Les 63 objets de référence disposent désormais de leurs modèles.
Les fenêtres restent décoratives et le miroir est une surface
stylisée, sans réflexion temps réel (Compatibility).
Les portes, collisions, déplacements et la règle des 8/8 sont
inchangés. Une lumière chaude locale a été ajoutée à la lampe.
L'éclairage général n'est pas augmenté.

12 anomalies supplémentaires, total 28 :
A51 neige TV ; A52 silhouette TV ; A53 lampe de table éteinte ;
A54 plante disparue (collision désactivée) ; A55 calendrier
passé au mois suivant ; A56 tableau manquant ; A57 tableau inversé ;
A58 rideaux rapprochés ; A59 ombre dans le miroir ;
A60 horloge sur pied retournée ; A61 photographie inversée ;
A62 applique murale disparue.
Les changements persistent pendant la boucle et sont restaurés
par le gestionnaire avant la suivante. Affichages TV statiques
(non animés). Toujours un seul événement comptabilisé par boucle.

Tests automatisés : 305 vérifications sous Godot 4.7.2
(52 + 41 + 43 + 89 + 80). Test d'import et tests headless.
Le rendu graphique et les performances sur le PC restent à vérifier.
godot --headless --path . --script res://tests/level_01/test_zone45.gd

La prochaine étape pourra traiter l'ambiance sonore, les anomalies
paranormales et les événements temporaires non comptabilisés.
La clé et le retour à la Safe Room sont encore à implémenter.
