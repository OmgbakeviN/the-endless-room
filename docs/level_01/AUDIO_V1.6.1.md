# V1.6.1 — Correctif des bruits de pas

Prérequis : V1.6 (Gameplay Audio). Arrêter le jeu, extraire le ZIP à la
racine du projet, accepter le remplacement, laisser Godot réimporter les
12 WAV et lancer le niveau 01 (F6).

Les pas utilisent désormais des impacts souples de chaussures :
- attaque progressive, contact talon/semelle, frottement discret ;
- sans résonance tonale bois contre bois ;
- quatre variations par surface (parquet, tapis et couloir) ;
- volume des pas réduit de 3 dB sur parquet/couloir et 2 dB sur tapis,
  en plus de la réduction des crêtes dans les fichiers WAV ;
- variation de hauteur réduite, cadence et détection des surfaces inchangées.

Aucun autre fichier audio n'est modifié. Pluie, vent, horloges, portes,
compteur, anomalies, collisions et progression restent identiques.
Les nouveaux sons sont des bruitages synthétisés originaux ; leur
réalisme et le confort du mixage restent à confirmer à l'écoute.

Le générateur Python facultatif generate_soft_steps.py régénère uniquement
les douze pas. Le générateur complet appelle aussi cette version afin de
ne pas réintroduire les anciens fichiers.

Validation : 80 assertions de la suite test_gameplay_audio.gd réussies.
