# Son de Rang Arena

Le projet fonctionne avec les emplacements audio vides. Les réglages s’appliquent sur chaque client. Le serveur dédié ne joue aucun son.

## Mettre ta première musique

1. Dépose ton fichier Ogg Vorbis dans `res://audio/musiques/` et attends son import dans Godot.
2. Double-clique sur `res://audio/banque.tres`. Dans l’inspecteur, glisse la piste sur **Menu**. Enregistre la ressource et relance avec F5.
3. Pour une boucle sans silence, prépare une piste coupée aux bonnes limites et active **Loop** dans Import puis réimporte. Le lecteur relance aussi les pistes de fond qui arrivent à leur fin. Les changements de piste utilisent un fondu de 0,65 s.
4. Dans Paramètres → Audio, ajuste Musique, puis Appliquer. Si tu n’entends rien, vérifie Général et Couper le son.

## Banque globale

Les dossiers facilitent le rangement. Seules les références de l’inspecteur déclenchent les sons. Utilise des WAV ou Ogg Vorbis. Désactive Loop pour tous les sons ponctuels.

| Dossier sous audio | Champs de banque.tres | Utilisation |
|---|---|---|
| musiques | menu, selection, combat | Boucles. La sélection reprend menu si selection est vide. |
| musiques | victoire, defaite | Une fois au bilan |
| ambiances | theatre, public | Boucles du menu et du combat |
| interface | survol, clic, notification | Boutons et arrivée dans le salon |
| combat | tour, deplacement | Début de ton tour et mouvement |
| combat | degats, mort | Réactions par défaut |

## Personnaliser une classe ou un sort

- Ouvre `res://personnages/lieur/classe.tres`. Glisse tes réactions dans **Son Degats** et **Son Mort**. Un champ vide utilise le son global associé.
- Pour Flambade, ouvre `res://personnages/flambeur/sorts/flambade.tres`. Affecte **Son Lancement** au geste et **Son Impact** à l’arrivée sur la cible. Les sorts communs se règlent de la même façon dans `res://donnees/sorts/`. Les sons de sort vides restent silencieux.
- Le curseur Effets pilote les sorts, les réactions et les mouvements. Les sons se jouent en stéréo sans spatialisation. Teste avec deux clients ou l’entraînement pour ajuster le mélange entre impact et réaction.
