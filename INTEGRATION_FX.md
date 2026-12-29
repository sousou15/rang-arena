# Rang Arena · Modèles et FX · Flambeur

Base du projet : v0.8.0, commit 928ccfd. Importer le dossier du jeu dans Godot 4.7.2. Laisser le premier import des GLB se terminer avant de lancer les clients.

## Essai local

Lancer le serveur et les clients depuis cette même version pour voir toutes les couleurs. Utiliser les scripts habituels ou les commandes suivantes depuis le dossier contenant project.godot, dans deux terminaux.

```sh
godot --headless --path . -- --serveur --sans-compte
godot --path . -- --sans-compte
```

Le mode sans compte sert au développement. Les comptes existants utilisent toujours l'API du projet. Les cinq clés color_1 à color_5 passent par les profils existants. Un serveur plus ancien ne transmet que la première teinte au combat. Le protocole reste à 8. Aucun changement de base de données.

## Intégration

- Les quatre fiches de personnage référencent les GLB, les animations, la taille et la clé classe_fx. Les menus utilisent idle_classe. Le combat emploie idle_combat, walking et les actions du squelette. Le Lieur passe de la lévitation à la marche par fondu. Les îlots n'ont pas changé.
- Les masques PNG et le shader de teinte sont dans rang_fx. Les modèles et leurs textures restent indépendants des choix de couleur de chaque instance. Le blanc pur restitue la zone d'origine.
- Les fiches de sorts conservent leurs identifiants. Le fichier sorts.json dans rang_fx indique les clips et les temps de référence à 30 images/s. Les variantes des sorts communs sont créées sur le lecteur local. Pour les silhouettes provisoires, les points d'attache sont estimés à partir de la hauteur.
- Les événements de combat viennent du serveur. La file côté client décale uniquement la représentation des actions, des impacts et des chiffres flottants. Les valeurs du HUD restent celles du dernier instantané reçu. Les FX du Lieur, du Siphon, du Farba et des sorts communs sont projetés dans l'espace écran, sous le HUD. Ils peuvent se superposer aux obstacles. La coque et les autres motifs de protection sont des effets brefs de lancement. La durée des états reste gérée par le combat.
- Pour régler une trajectoire ou un point de départ, voir rang_fx/sort_combat.gd et rang_fx/repere.gd. Le shader reference.gdshader utilise les indices de la liste IDS dans sort_combat.gd.

## Flambeur

Le modèle de personnages/flambeur/modeles contient les textures et les clips. Son masque dans rang_fx/flambeur.png distingue les étoffes rouges, les cheveux, le gilet et le pantalon, les ornements, puis les marques des bras. Les couleurs de chaque joueur restent indépendantes.

Les six fichiers .res dans rang_fx/flambeur contiennent les maillages animés de l’atelier 6.1 à 30 images/s. Le client les charge au premier lancer du sort et réutilise les maillages. Le matériau et la lumière sont propres à chaque effet. Le shader non éclairé écrit sa couleur dans ALBEDO. Les effets évoluent dans le monde 3D et les obstacles peuvent les masquer.

Pour tester, créer ou modifier un Flambeur puis entrer en combat. Essayer Sang brûlant à trois cases et Ruée furieuse sur une ligne dégagée. La portée du lien suit la case visée et la trajectoire de la ruée aboutit à la case reçue du serveur. Aucun changement de protocole ou de base de données.

## Tests

```sh
bash tests/lancer_tests.sh
godot --headless --fixed-fps 30 --quit-after 1700 res://tests/integration_fx.tscn -- --sans-compte
```

Le test d'intégration utilise des instantanés locaux de démonstration. Il vérifie les palettes, 40 lancers couvrant 30 sorts et les 201 images du Flambeur, deux actions rapprochées, la marche, le retour au repos et la mort. Le message final attendu commence par INTEGRATION FX OK. Pour enregistrer des images de contrôle, définir RANG_CAPTURES avec un dossier existant et retirer --headless.
