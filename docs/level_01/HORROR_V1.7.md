# The Endless Room — V1.7 (Horror systems)

## Installation
Patch de la version V1.6.1 : fermer la partie, extraire à la racine du projet Godot (là où se trouve project.godot), accepter les remplacements, attendre l'import des WAV et PNG. Relancer la scène habituelle. Ne pas écraser .godot ni project.godot. Le projet ne nécessite aucun plugin externe.

## Règles conservées
- Boucle de mémorisation : aucune anomalie ni manifestation.
- Après la première sortie normale : chercher uniquement les changements des objets de référence.
- Les 28 anomalies classiques restent disponibles. Les 10 séries ci-dessous ont trois stades chacun. Quand une série est tirée, son stade progresse sur les deux prochains passages corrects, puis un nouveau tirage a lieu. Une erreur ou R rétablit la salle originale.
- L'historique mémoire contient jusqu'à 128 décisions (identifiant/stade/choix/résultat). R efface cet historique. Pas de sauvegarde disque ni d'affichage de solution.
- Les visiteurs, sons et screamers ne comptent JAMAIS dans la réponse, ne tuent pas et ne bloquent pas physiquement. Leur générateur est indépendant de l'identifiant de l'anomalie. Aucun événement pendant l'observation de référence ou après 8/8.
- Les effets temporaires sont annulés AVANT la restauration / évolution des anomalies à chaque passage. Les états précis de l'éclairage, des écrans et des flux audio sont sauvegardés pour la restitution.
- Un seul événement actif, repos aléatoire de 10 à 25 secondes, screamers plus rares (38–65 s de délai minimum après un screamer, initialement 22 s) ; l'ordonnanceur sélectionne des contextes appropriés selon la position et le regard. La sortie, la note et les transitions ne sont pas interrompues.
- La série augmente légèrement la fréquence globale des boucles avec anomalie par rapport à un tirage indépendant à 50 %.

## Anomalies persistantes (P01–P10)
| ID | Stades 1 → 2 → 3 |
|---|---|
| P01 | Photo de famille remplacée par un portrait de profil → regard de face → cadre vide |
| P02 | TV parasitée → silhouette → capture de la pièce par caméra fixe, écran basse résolution 256×144 (un rendu par activation) |
| P03 | Fauteuil avance et pivote progressivement vers l'arrière du salon sans bloquer les sorties |
| P04 | Horloge 10h → 11h → minuit |
| P05 | Vase lévite à 28 → 56 → 84 cm au-dessus de sa position initiale |
| P06 | Poupée pivote progressivement, puis flotte |
| P07 | Grand tableau incliné de 60° → 120° → 180° |
| P08 | Coussin bleu → rouge et autre coussin absent → noir et deux coussins absents |
| P09 | Rideaux se rapprochent progressivement |
| P10 | Un → deux → trois livres disparaissent |

## Visiteurs (V01–V10)
Homme sans visage assis et observateur ; femme face au mur et pleurs ; géant qui se penche ; enfant assis qui fredonne ; observateur aux fenêtres qui change de fenêtre ; rampant animé ; imitateur qui utilise les positions passées du joueur avec environ 3 s de retard ; homme qui frappe et s'arrête s'il est observé ; visiteur souriant qui murmure et peut se précipiter ; silhouette suspendue. Modèles facettés et animés générés par script, sans maillages lourds ni physique. Premières silhouettes prototypées, à affiner visuellement après test sur le PC.

## Événements (E01–E15)
Coupure partielle avec souffle, coups à la porte, respiration, pas invisibles, téléphone (sonnerie suivie d'un murmure), gramophone (mélodie originale déformée), pleurs, ombre fugace, rire, silence des ambiances, lumière instable, souffle chuchoté, course invisible, TV temporaire, murmures successifs spatialisés.
Les sons de voix sont des effets synthétiques non verbaux : les répliques enregistrées du GDD et l'interaction de décrochage du téléphone seront une passe de finition séparée. Pas de fichier audio externe.

## Screamers (S01–S15)
Visage de proximité, fenêtre, retournement, télévision, main sous la table, chute, miroir, bruit de porte derrière le joueur (non physique), obscurité puis silhouette, fauteuil, plafond, charge d'un visiteur, traversée rapide, fausse sortie, cri invisible. Apparitions courtes, sons plafonnés, aucune secousse imposée. Le cri est un effet synthétique, pas une vraie voix enregistrée. Les contextes proches des fenêtres, de la TV, de la table, du miroir et des sorties sont filtrés automatiquement.

## Audio doux
Les trois WAV des portes ont une attaque progressive et une friction feutrée. Ouverture/fermeture : gain -12 dB au lieu de -6 ; verrou à -18/-15 dB. Les pas V1.6.1 et les autres ambiances sont conservés.

## Prévisualisation facultative (aucun texte en jeu)
Ouvrir level_01_greybox.tscn, sélectionner Level01Greybox à la racine. Dans l'inspecteur, cocher **Horror Debug Preview**. Lancer F6 ou F5, traverser d'abord AUCUNE ANOMALIE, rentrer dans le salon. Ensuite :
- F7 : série persistante suivante, stade par stade (30 étapes).
- F8 : visiteur suivant (10).
- F9 : présence/événement suivant (15).
- F10 : screamer suivant (15).
- F11 : annuler l'événement et restaurer les anomalies normales.
Chaque commande affiche uniquement l'ID dans la console Godot, pas à l'écran. Les placements spécifiques peuvent être hors du champ de vision : tourner la caméra ou approcher la zone. Le mode normal respecte le contexte automatiquement. R redémarre.
Décocher Horror Debug Preview avant la version de jeu. Les options **Horror Enabled** et **Horror Reduced Intensity** permettent de désactiver ou réduire les événements.
Les énergies lumineuses ne produisent pas de flash blanc ; les sons ne changent pas le gain global.

## Vérification
Tests headless : anciens tests de collisions, modèles, audio, boucle, catalogue (adapté aux trois stades), nouveau test test_horror.gd. Les contrôles valident les 40 manifestations, les trois stades de chaque série, le caractère non bloquant, les restaurations, l'historique, le 8/8 et le reset. Le rendu visuel, l'écoute réelle et le dosage de la peur sur PC restent à valider en jouant.
