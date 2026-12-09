QUIET STUDY — 05 | LA PORTE INTERACTIVE DU MANOIR
================================================
Godot 4.x | Rendu Compatibility | Pack additif | Pré-requis : pack 01 Architecture.

INSTALLATION (prototype 6 x 6 x 3 m)
1. Fais une copie de prototype_room.tscn avant de modifier la scène.
2. Extrais ce ZIP directement à la racine de ton projet Godot (au niveau
   de project.godot). Fusionne les dossiers assets, scenes et scripts.
   Aucun fichier provenant des quatre packs précédents n'est remplacé.
3. Dans Godot, ouvre prototype_room.tscn. Attends l'import du GLB.
4. Supprime uniquement l'ancien WallSouth (mur Z = +2.9), y compris sa
   collision. Si le lambris sud est un nœud indépendant, supprime aussi
   UNIQUEMENT le lambris de ce mur. Conserve les autres murs, le sol,
   le plafond, le mobilier, les décorations et le joueur.
5. Instancie res://scenes/architecture/south_wall_with_manor_door.tscn
   sous le nœud racine de prototype_room.tscn (pas sous un autre mur).
6. Sélectionne SouthWallWithManorDoor, règle Transform > Position
   X = 0 | Y = 0 | Z = 2.9. Rotation (0, 0, 0), Scale (1, 1, 1).
   Le Y est 0 car l'origine du nouveau mur est au niveau du sol.
   Vérifie que cela correspond bien à l'ancien WallSouth.
7. F6 pour lancer la scène, retourne-toi vers le mur sud, approche-toi
   et vise le centre de la porte (distance maximale 2.3 m).
   [E] Ouvrir apparaît. Appuie E : ouverture vers l'extérieur.
   Vise le passage ou le vantail, appuie E : fermeture.
   Si tu te tiens dans la zone de rotation, éloigne-toi pour fermer.
   Aucun changement de player.gd ni de l'Input Map n'est nécessaire.
   La souris doit être capturée comme dans les déplacements habituels.

Le passage derrière la porte est un petit sas temporaire avec sol,
murs, plafond et une faible lumière. Il bloque le vide et pourra
être remplacé par le couloir de mission plus tard.

FICHIERS
assets/models/manor/manor_door_leaf.glb : modèle 3D optimisé, cinq
 groupes de matériaux, charnières, serrure et poignée en laiton.
scenes/objects/manor_door.tscn : porte autonome avec cadre, vantail
 AnimatableBody3D, collisions, cible d'interaction et UI.
scenes/architecture/south_wall_with_manor_door.tscn : mur complet
 avec ouverture physique, lambris et porte.
scenes/architecture/manor_test_landing.tscn : petit sas.
scripts/manor_door.gd : interaction E, ouverture/fermeture,
 verrouillage et contrôle de la zone de fermeture.

POUR LA SUITE
Pour tester une porte verrouillée : ouvre manor_door.tscn, sélectionne
 sa racine ManorDoor et coche Locked dans l'Inspecteur. Ne sauvegarde
 pas ce changement sur le modèle d'origine si tu veux conserver
 cette porte déverrouillée. Le script permet set_door_locked(false)
 pour le futur système de clés. Le système de clés n'est PAS inclus.

VALIDATION
Import Godot 4.7.2 Compatibility ; tests headless réussis : visée,
 ouverture/fermeture, collisions fermées/ouvrantes, mur, verrouillage,
 prévention de fermeture dans la zone du joueur et sol du sas.
 Le modèle et le décor du projet réel doivent encore être vérifiés
 ensemble dans ton éditeur, car prototype_room.tscn n'a pas été fourni.
