# The Endless Room — V1.6 : Audio du gameplay

## Installation
Prérequis : V1.5. Extraire le patch à la racine du projet (au niveau de
`project.godot`), accepter les remplacements et laisser Godot importer les WAV.
Ouvrir `res://scenes/levels/level_01/level_01_greybox.tscn` et lancer F6.
Aucun plugin, aucune dépendance externe à l'exécution, aucun changement de
project.godot ni du contenu de la salle.

## Sons ordinaires (GDD, section 16)
- Sept sources 3D en boucle : pluie à chaque fenêtre, vent extérieur, deux
  horloges, léger bourdonnement près de la lampe et fond de pièce.
- 12 variantes de pas : quatre pour le parquet, le tapis et le couloir.
  Cadence par distance réelle parcourue (0,68 m), pas de son à l'arrêt,
  en l'air, contre un obstacle ou pendant une téléportation.
- Trois variantes de craquement naturel du bois, espacées aléatoirement.
- Porte : ouverture, fermeture et déclic mécanique synchronisés à l'animation.
- Manipulation de la note : froissement du papier.
- Compteur : bruit de mécanisme après une réponse correcte, bref
  abaissement de l'ambiance et retour mécanique après une erreur, tintement
  mécanique à 8/8. Aucun son de score à la première traversée normale.

L'ambiance de référence ne contient ni musique horrifique, ni visiteur,
ni screamer. Les sources ordinaires ne lisent pas l'identifiant d'anomalie
et ne changent donc pas selon qu'une boucle contient une anomalie ou non.
Les retours de score n'arrivent qu'après la décision.
Les 28 anomalies existantes, les collisions et les règles 0/8–8/8 sont intacts.

## Mixage
Sur le nœud racine Level01Greybox :
- Gameplay Audio Enabled : active/désactive l'audio du niveau au lancement.
- Gameplay Audio Gain Db : niveau global du gameplay (-24 à +6 dB ; 0 par défaut).

Le directeur crée à l'exécution les bus EndlessRoom, EndlessRoomAmbience,
EndlessRoomFoley et EndlessRoomFeedback si absents. Il conserve les réglages
des bus déjà présents. La réverbération légère est sur Foley uniquement.
Les sources sont spatialisées avec attenuation et distance maximale.
Les effets peuvent être remplacés par des enregistrements réalistes en
conservant les noms. Aucun son externe sous licence n'a été utilisé.
Toutes les ressources sont synthétisées originalement en mono PCM 16 bits
22,05 kHz. Le générateur Python facultatif est dans tools/audio ;
il nécessite numpy et scipy, mais Godot n'en a pas besoin.

## Structure / extensions futures
- scripts/level_01/gameplay_audio.gd : directeur, routage et sons.
- greybox_player.gd : signal footstep, émis après déplacement physique.
- greybox_loop_door.gd : signaux motion_started, motion_finished, motion_reset.
- greybox_level.gd : raccordement, note et réinitialisation.
- assets/audio/level_01 : 28 WAV + métadonnées d'import.
- tests/level_01/test_gameplay_audio.gd : tests audio dédiés.

Un directeur horrifique indépendant pourra être ajouté séparément, sans
lier ses événements au catalogue d'anomalies. La voix « Encore une fois »,
les murmures, pas invisibles, parasites TV horrifiques, présences et screamers
sont réservés à l'étape suivante. La transition depuis la Safe Room sera
intégrée avec le raccordement des scènes, non modifié dans ce patch.

## Tests
305 vérifications précédentes + 80 audio = 385 vérifications.
Les cinq suites existantes désactivent l'audio pour isoler leurs assertions ;
la suite audio réalise les tests dédiés (import, sources, pas, portes, note,
retour de score, mute). Les tests headless vérifient le fonctionnement
logiciel, mais pas la qualité du rendu audible sur les enceintes du joueur.

```sh
godot --headless --path . --script res://tests/level_01/test_gameplay_audio.gd
```
