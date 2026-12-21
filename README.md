# Rang Arena — prototype 0.1

Projet Godot autonome issu du moteur de combat de Rang. L'ancien projet n'est pas nécessaire.
Aucune exploration, aucun niveau de puissance, pas de compte en ligne ni de Docker.

## Lancer sous Windows

1. Dézipper **dans un dossier vide** `rang-arena` (ne pas écraser Rang).
2. Importer `project.godot` dans Godot et attendre la fin de l'import. Version cible : Godot 4.7.2 ; tests réalisés avec Godot 4.8 stable.
3. Dans PowerShell, à la racine du dossier (avec ton chemin réel vers Godot) :

```powershell
$godot = "C:\chemin\Godot_v4.7.2-stable_win64.exe"
.\lancer_serveur.ps1 -Godot $godot
```

Si PowerShell bloque le script, autoriser uniquement pour cette session :
`Set-ExecutionPolicy -Scope Process Bypass`, puis relancer le script.
Le serveur reste dans cette fenêtre. Ctrl+C pour l'arrêter.
Si le port est occupé, utiliser `-Port 7778` et entrer 7778 dans le menu Salons de chaque client.

4. **F5** dans Godot : le menu client s'ouvre. Tu peux aussi ouvrir d'autres clients dans un autre PowerShell :

```powershell
.\lancer_client.ps1 -Godot $godot
.\lancer_client.ps1 -Godot $godot
```

5. Dans chaque client : Personnages → nom + classe → Enregistrer → Sorts (4 communs) → Salons.
   - En local : adresse **127.0.0.1**, port **7777**.
   - Un joueur crée le salon, transmet son code aux autres.
   - Les autres rejoignent ce code. Chacun choisit son équipe et se met prêt.
   - L'hôte lance lorsque les équipes sont équilibrées (1v1, 2v2, 3v3, 4v4 ou 5v5).
   - Placement sur ses cases colorées puis Prêt (F1). Choisir un sort, cliquer une case autorisée. F1 termine le tour. Échap ou clic hors cible annule un sort.
   - Entraînement lance un duel contre l'IA sur ce même serveur.

## Hébergement

Le serveur Godot est autoritaire : il valide les actions, le placement, les tours, les coûts, les portées et les effets. Plusieurs salons peuvent exister sur le même serveur.
Sur un LAN, les amis utilisent l'IP locale du serveur. Pour Internet, un serveur accessible à tous avec UDP 7777 autorisé et éventuellement redirigé est nécessaire. Le réseau utilise ENet. Docker, comptes, authentification, stockage serveur et matchmaking classé sont volontairement hors périmètre. Ce prototype n'est pas durci pour une exposition publique et n'a pas été testé sur Internet.

## Modifier le contenu sans réécrire le moteur

| Besoin | Ressource |
|---|---|
| Statistiques et sorts de classe | `donnees/classes/*.tres` |
| 30 sorts de classe + 6 communs | `donnees/sorts/*.tres` |
| Icônes de sorts (provisoires) | `assets/*.svg`, champ `icone` |
| Portraits | Champ `portrait` de la classe |
| Plan 21 × 21, A/B placement, # obstacle, . sol | `donnees/grand_theatre.tres` |
| Fond peint | `assets/theatre.png` |
| Plateforme et obstacles 3D | `vue/decor.gd`, `vue/plateau.gd` |
| Animation / son de réception | `vue/entite_vue.gd` |
| Réseau et salons | `arena/reseau.gd` |
| Catalogue et choix des sorts communs | `arena/catalogue.gd` |

### Modèles 3D

Dans Godot, importer ton GLB/GLTF, créer une scène avec une racine Node3D dotée de `vue/entite_vue.gd` et instancier ton modèle en enfant. Placer les pieds sur Y=0, centrer sur X/Z, hauteur indicative 1,65 à 1,9 unités. Le modèle regarde vers +Z par défaut ; régler `decalage_rotation` sinon.
Dans la ressource de classe correspondante, renseigner `scene` avec cette scène. Sans scène, le personnage utilise un mannequin 3D coloré.
Un matériau StandardMaterial3D nommé exactement `personnalisable` peut recevoir la couleur choisie dans le menu. Le matériau est dupliqué par personnage.
Dans l'Inspecteur de la racine, configurer les noms exacts des clips de l'AnimationPlayer : `anim_repos`, `anim_marche`, `anim_lancer`, `anim_degats`, `anim_mort`, `anim_victoire` puis `son_degats` et `son_mort`. AnimationPlayer doit être un descendant nommé AnimationPlayer. Les clips absents sont ignorés (mannequin animé de manière minimale). Les personnages décédés sont retirés après le clip de mort.

### Sorts, animations, VFX et sons

Chaque ressource Sort a un groupe Présentation :
- `animation_lanceur`, `animation_cible` : noms de clips (sinon animation de classe).
- `son_lancement`, `son_impact` : AudioStream WAV/OGG.
- `effet_lancement`, `effet_impact` : scènes Node3D / particules.
- `projectile` : scène Node3D déplacée du lanceur à la cible.
- `duree_visuelle` : durée indicative du projectile/de l'animation. La mécanique reste indépendante du graphisme.

Les ressources sont déjà reliées à la présentation du combat ; les modèles et sons définitifs ne sont pas inclus. Le serveur fixe un délai entre actions, indépendant des clips. Longs clips ou effets complexes demanderont une seconde passe de synchronisation artistique. Les déplacements forcés sont actuellement réconciliés sur la position serveur.

## Équilibrage

16 PA, 6 PM, 1 500 Intensité. Les couleurs servent à l'identité visuelle, pas à cinq voies élémentaires. Flambeur 11 000 PV, Lieur/Farba/Lumpen 10 000, Siphon 15 000 et 2 Emprise/Entrave. Le coup critique global est à 10 %, +25 % de dégâts. Les valeurs sont une base de test, pas un équilibrage compétitif garanti. Les instances et ressources sont conçues pour ajouter les classes/sorts sans toucher aux règles réseau.

## Vérification

```powershell
& $godot --headless --path . --script res://tests/regles.gd
```

Tests de règles : 36 sorts, statistiques, carte symétrique, placement à 10, validation de commandes, déplacements, dégâts et soins, buff, poison, entraves. Des scènes de test client et serveur local sont dans `tests/` (les scénarios automatisés réseau utilisent des fichiers temporaires Linux ; ne pas les lancer pour jouer sous Windows).

**Limites** : modèles provisoires, icônes génériques, animations et sons définitifs à intégrer, IA simple, aucune persistance de comptes sur le serveur. Les profils sont enregistrés localement dans `user://personnages.json`. Les parties vivent en mémoire serveur ; les reconnexions de la session sont possibles pendant un délai de 60 s, sans garantie de reprise après fermeture du jeu.
