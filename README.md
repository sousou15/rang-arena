# Rang Arena — prototype 0.8.6

Jeu tactique multijoueur au tour par tour (Godot 4.7.2, rendu Compatibility).
Depuis la 0.6, le jeu utilise des **comptes** : connexion, personnages, couleurs, sorts,
historique et statistiques sont gérés par l’API **rang-arena-backend** (FastAPI + PostgreSQL),
un dépôt séparé. Le serveur Godot reste seul juge du combat et dépose lui-même les résultats.

```
Client Godot ──HTTP──► API (comptes, personnages, historique, tickets)
     │                    ▲
     └──ENet (ticket)──► Serveur Godot ──HTTP + clé serveur──┘ (tickets, personnages, résultats)
```

## Vidéo d'ouverture (version et protocole inchangés)

- Jouée **une fois par lancement**, juste après la connexion et la cinématique du Lieur, avant l'Accueil (aussi après une reprise de session « Rester connecté »). Jamais sur le serveur ni sans écran. **Totalement indépendante** des « animations de connexion » (qui ne concernent que le Lieur de l'écran de connexion).
- **Échap** met la vidéo en pause et ouvre une fenêtre du menu « Passer la vidéo d'ouverture ? » : case « Ne plus afficher », boutons « Reprendre » et « Passer » (Échap dans la fenêtre = Reprendre).
- **« Ne plus afficher »** est enregistré côté client (`videos_masquees` dans `user://options.cfg`) **par identifiant de vidéo** : une autre animation, ou une nouvelle version de la vidéo, s'affiche quand même.
- **Paramètres › Général › Vidéos** : interrupteur « Vidéo d'ouverture » pour la réactiver.
- Fichiers : `ui/ouverture/video_ouverture.gd` (`VideoOuverture`), `ui/ouverture/ouverture.ogv` (Ogg Theora 1080p 30 i/s, 110 s, ~154 Mo, **sous LFS** : règle `ui/ouverture/*.ogv` dans `.gitattributes` ; `jugement.ogv` et `attente.ogv` ne changent pas).

**Remplacer la vidéo d'ouverture (futur patch)** :
1. Convertir la nouvelle vidéo en Ogg Theora (Godot ne lit pas le MP4), par exemple :
   `ffmpeg -i Nouvelle.mp4 -c:v libtheora -b:v 12M -qmin 1 -c:a libvorbis -q:a 6 -ar 48000 ouverture.ogv`
2. Écraser `ui/ouverture/ouverture.ogv` (même nom, même dossier : elle reste sous LFS).
3. Dans `ui/ouverture/video_ouverture.gd`, changer l'identifiant de `ACTUELLE` (`ouverture_v8` → `ouverture_v9`). Les joueurs qui avaient masqué l'ancienne voient la nouvelle une fois. Sans changer l'identifiant (simple correction), ceux qui l'avaient masquée ne la revoient pas.

## HUD de combat compact, fiche fixe, vol de vie visible (version et protocole inchangés)

- **Barre compacte (option A)** (`ui/cadre_hud.gd`) : un seul bloc de 86 px (au lieu de 180) avec le cadran du tour, les fioles PA / PV / PM (qui dépassent vers le haut) et les 10 sorts. On la déplace par la poignée à points de gauche ; elle reste dans l'écran (fioles comprises), se colle à un bord à moins de 24 px, et sa place est retenue (`barre_position` dans les préférences). Par défaut : en bas à droite, sur les nuages, où elle ne cache aucune case du Grand Théâtre. Paramètres › Combat › « Position de la barre » la remet en place. Un clic sur la barre ne part plus vers le plateau. Si la barre est en haut, l'infobulle des sorts passe dessous.
- **Fiche du personnage survolé** (`ui/fiche_tactique.gd`) : fixe en haut à droite, sous le compteur du tour, sur les gradins ; elle ne cache plus les cases de déplacement. Si la barre occupe cette place, la fiche passe en haut à gauche.
- **Étiquette au-dessus de la tête** (`ui/info_survol.gd`) : nouveau style violet et doré (comme le compteur), nom, PV avec cœur, bouclier, et une barre de PV qui montre la perte prévue (rouge pâle) et le soin prévu (vert).
- **Vol de vie** (règle inchangée : un pourcentage des dégâts passés après le bouclier, sans dépasser les PV max du lanceur) :
  - l'infobulle du sort affiche « ♥ Vol de vie 50 % : +120 à 160 PV » (avec ALT : rappel de la règle et valeurs en critique) ;
  - au lancer, un coup de soin sur le lanceur suit le coup de dégâts : chiffre vert flottant et ligne « +N PV » dans le journal ;
  - la prévisualisation affiche le vol au-dessus du lanceur, comme dans Dofus (somme sur toutes les cibles, plafonnée à ses PV manquants ; rien s'il est à PV max).
- **Soins prévisualisés** : un sort de soin (Conservation, Jugement…) affiche « +X à +Y » au-dessus de l'allié survolé, plafonné à ses PV manquants.
- La surpuissance du vol de vie (dégâts au-delà des PV restants de la cible) est laissée telle quelle : la prévisualisation suit exactement la règle actuelle.

## Grand Théâtre redessiné (vue seulement, version et protocole inchangés)

Le combat au Grand Théâtre reprend l'illustration validée (`assets/grand_theatre/`) : gradins,
rideaux, balcons, ciel, parquet et damier. Les données de jeu ne changent pas : 21 × 21,
29 obstacles, 412 cases libres, départs A et B ; `donnees/grand_theatre.tres` n'est pas modifié.

- **`vue/decor_theatre.gd`** (`DecorTheatre`, hérite de `Decor`) : choisi dans `main.gd` seulement
  pour cette carte (`DecorTheatre.pour`). Les autres cartes gardent `Decor`.
- **Fond redressé** : une seule malle fixée au monde, sans parallaxe. Le plateau a 22 × 22
  sommets aux positions de la grille, avec les UV de l'illustration (formule de
  `Alineacion.md`). Une bande relie chaque côté du losange au coin de l'image qui lui fait face,
  reculée le long de la vue : elle reste toujours derrière le jeu.
- **Caméra** : même azimut. La hauteur (31,3°) et l'échelle sont réglées pour que le losange
  occupe à 100 % la même place que dans l'illustration (pointes à 836,110 / 1567 / 836,869 /
  105). Le zoom (100 à 200 %), le glisser et le retour à 100 % ne changent pas.
- **Reliefs** : un module d'une case par obstacle lu dans `grille.obstacles`, canton de 0,26,
  cantons #602131 / #8C3530, rivets, filet de laiton à 91 %, motif doré droit à l'écran
  (17 soleils, 10 masques, Fanaux en (2,9) et (18,11)). Une malle et quatre matériaux partagés.
  Une seule ombre de contact courte pour tout le plateau (aucun contour au sol).
- **Plateau** : branche `decor_naturel` (inutilisée jusqu'ici) : les dalles restent pour les
  marques (portée, chemin, zone, glyphes) sur une base transparente. `effacer` fait réapparaître
  le parquet. Ni damier, ni joints, ni cubes en double.

En GL Compatibility, les couleurs des shaders sont écrites telles quelles (sRGB), sans conversion.

## Classe Syro — invocations (modèle provisoire, version et protocole inchangés)

Syro, « Le Fossoyeur des Neiges » (`personnages/syro/`) : Invocation · Soutien, ordre 90,
10 000 PV, 16 PA, 6 PM, intensité 1 500. Images et six icônes : celles fournies, copiées
telles quelles (`illustrations/`, `icones/`).

| Sort | PA | PO | Effet (valeurs réelles, × 16) |
|---|---|---|---|
| Invocation : Décongelé | 6 | 1–3, LDV | case libre, relance 4 |
| Invocation : Bonhomme | 4 | 1–3, LDV | case libre, relance 3 |
| Invocation : Grelottant | 5 | 1–3, LDV | case libre, relance 4 |
| Faux de glace | 4 | 1–6, LDV | 288–320 aux ennemis d'une croix de rayon 1 (centre vide permis, jamais les diagonales) |
| Conservation | 2 | 0–5, LDV | soin 144–160 (jets 9–10) à un allié vivant, Syro ou une invocation ; 3 par tour |
| Debout les morts ! | 3 | 0 | Syro seul : 200 de bouclier et +2 PA pendant 3 tours (16 → 15, puis 18, 18), relance 5 |

Arrondis : le brief demandait 280–320 et 140–170 ; le moteur multiplie chaque jet par 16, donc
le jet 18–20 donne 288–320 et 9–10 donne 144–160.

**Créatures** (`personnages/syro/invocations/`) : fiches hors de `classe.tres`, donc hors du
catalogue et de l'API ; permanentes ; dégâts fixes, sans critique ni intensité ; disparaissent
à la mort de Syro et ne comptent pas dans le résultat officiel.

| Créature | PV | PM | Sorts (6 PA) |
|---|---|---|---|
| Décongelé | 1 500 | 4 | Morsure 800, PO 1 ; va vers l'ennemi le plus proche |
| Bonhomme | 650 | 10 | Charge 300, PO 1 ; poursuit l'ennemi accessible le plus fragile (`ia_cible = "fragile"`) |
| Grelottant | 800 | 6 | Pulsation 250 aux ennemis d'un losange de rayon 3 autour de lui (2 PA, 2 fois) ; Carapace 400 sur lui pour 1 tour (2 PA, relance 2) |

*Portée provisoire du Bonhomme* : la charge est une attaque au contact (PO 1) après sa course
de 10 PM ; à revoir si elle doit devenir une vraie charge à distance.

**IA** (`combat/ia_tactique.gd`, générique, lue dans les effets) : un invocateur prend d'abord
son bonus de PA, puis invoque sur la case libre la plus proche d'un ennemi ; soigne avec le
plan de soin existant et vise la croix avec l'IA de base. Une attaque centrée sur soi
(Pulsation) se joue depuis la case atteignable qui touche le plus d'ennemis. La carapace passe
par le plan de bouclier existant (relance 2 : jamais en boucle).

**Cumul mesuré** (aucune limite ajoutée) : en partie longue IA contre un ennemi qui ne meurt
pas, 3 créatures au tour 1, 6 au 5e, plafond de 8 quand plus aucune case libre n'est à portée
(carte de test 9 × 7). Sur une vraie carte, ~1 créature de plus tous les deux tours.

**Modèle provisoire** (`modeles/Syro_Provisoire.tscn`, géométrie Godot, aucun fichier
importé) : ~2,1 m pelle comprise, origine aux semelles ; clips `idle_classe` (appuyé sur la
pelle), `idle_combat`, `run`, `hit`, `cast_one_hand`, `death`, `victory` ; pelle détachable ;
points FX `FX_Main`, `FX_MainG`, `FX_Pelle`, `FX_Poitrine`, `FX_Dos`. Cinq zones de couleur
(frac, pantalon, bottes, cuivre, fourrure) multipliées par la couleur choisie ; peau, cheveux
et glace jamais teintés. Même système pour les trois silhouettes de créatures. Les modèles ne
sont chargés qu'à l'affichage (jamais par le serveur).

**Effets** (`vfx/fx_syro.gd`) : croûte de glace, spirale de neige, double anneau de givre,
croissant et fissures sur les 5 cases de la croix, ruban blanc, main spectrale, morsure,
carapace et pulsation qui dessine le vrai losange. Aucune règle ne dépend d'un effet ; rien
n'est construit en mode serveur.

Backend : `syro` ajouté à `CLASSES`, même version de catalogue, aucune migration.

## Classe Mili — placement et distance (version et protocole inchangés)

Mili, le fennec de Seraghan (`personnages/mili/`) : Placement · Distance, ordre 100,
10 000 PV, 16 PA, 6 PM, intensité 1 500, critique 10 %, amplification 25 %, entrave 1. Images et
icônes fournies, copiées telles quelles ; seuls les imports des icônes sont réduits à 160 px.

| Sort | PA | PO | Par tour | Effet (valeurs réelles, × 16) |
|---|---|---|---|---|
| Mirage | 4 | 1–5 | 1 | échange les places, puis 192–224 |
| Sirocco | 3 | 1–7 | 2 | 160–192 et attire de 2 cases, aussi en diagonale |
| Bourrasque | 2 | 1–9 modifiable, en ligne | 3 | 96–128 et repousse de 1 case |
| Pas des dunes | 3 | 1–4, en ligne | 1 | élan jusqu'à une case libre, toutes les cases traversées libres |
| Tempête de sable | 4 | 1–6 modifiable, en ligne | 3 | 272–320 aux ennemis de trois couloirs de trois cases |
| Peau de grès | 4 | 1–5 | 2 | 64–80 et +5 Densité générale sur Mili, 2 tours, deux charges au plus |

Les six demandent une ligne de vue. Tous les chiffres sont dans `personnages/mili/sorts/*.tres`.

**Extensions communes** (aucune autre classe ne change de résultat aujourd'hui) :

- `EffetDeplacement` : règles de Dofus pour toute poussée ou attraction. Diagonale exacte :
  déplacement en diagonale, distance divisée par deux et arrondie au supérieur, arrêté si une des
  deux cases voisines du passage est occupée. Hors ligne et hors diagonale : tout droit sur l'axe
  le plus long. Les autres poussées du jeu se lancent déjà en ligne.
- `avant_degats` : l'échange de Mirage se joue avant ses dégâts, même mortels.
- `ZoneEffet.Forme.COULOIRS` : couloirs parallèles ; un obstacle n'arrête que le sien.
- `EffetCaracteristique` : `sur_lanceur` et `cumul_max` (au plafond, la plus ancienne charge part).

**IA** (`plan_placement`, réservé aux kits qui poussent, attirent et échangent) : note chaque
lancer par PA, pousse ou attire pour aligner deux ennemis avant la Tempête, refuse un Mirage qui
l'exposerait davantage, recule quand il ne peut plus frapper.

**Modèle** (`modeles/Mili_Arena.glb`) : ~43 500 triangles, 26 animations, 7 expressions, éventail
articulé, LOD coupés à l'import. Cinq zones de couleur : djellaba, broderies et éventail, turban,
cuir et bois, pelage. Masque et lueur des broderies : `rang_fx/mili.png`.

**Effets** (`vfx/sable/`) : vrais maillages de sable, vent et grès. `sable.gd` reçoit de la scène les
trajets et les cases de l'instantané ; `gres_tenu.gd` garde les plaques sur l'avant-bras tant que
la Densité est active. Rien n'est construit en mode serveur.

**Îlot** (`ui/rang/ilots/ilot_mili.scn`) : grès, palmier bas, sable animé (`dune.gdshader`).
**Sons** : champs laissés vides, à remplir plus tard.

Backend : `mili` ajouté à `CLASSES`, même version de catalogue, aucune migration.

## Classes Silex et Kinnik (sans modèle 3D, version et protocole inchangés)

Images de classe (`illustrations/`) **provisoires** : simples silhouettes avec l'initiale, à
remplacer. Icônes de sorts provisoires (celles de référence pour Cristallisation et Coup de
pinceau). FX provisoires communs dans `rang_fx/eclat_provisoire.gd`.

### Silex — Protection · Distance (ordre 70, **9 000 PV**)

| Touche | Sort | PA | PO | LDV | Limite | Effet |
|---|---|---:|---|---|---|---|
| 1 | Facette | 3 | 1–6 | oui | 2/tour | 320–368 dégâts |
| 2 | Prisme | 4 | 2–7 | oui | 2/tour | 416–464 dégâts |
| 3 | Écrin | 4 | 0–6 | oui | 1/tour | 800 de bouclier à un allié ou à Silex, 2 tours du receveur |
| 4 | Verrière | 5 | 1–5 | oui | relance 2 | 450 de bouclier à chaque allié du losange de rayon 2 (Silex compris), 2 tours |
| 5 | Contre-jour | 3 | 1–5 | non | relance 2 | 500 de bouclier à un autre allié, 1 tour, même derrière un mur |
| 6 | Cristallisation | 4 | soi | non | relance 5 | double les boucliers restants de tous les alliés vivants, 1 tour |

- Dégâts : tirages 20–23 et 26–29 (× 16, exacts). Boucliers en points absorbables, sans
  multiplicateur.
- Cristallisation : une seule mesure par receveur ; couche temporaire placée **en tête** (elle
  part en premier, l'ordre des autres boucliers ne change pas) et retirée seule à expiration
  (600 → 1 200 → 800 après 400 reçus → 600). Les couches de Cristallisation ne comptent pas et
  ne se cumulent pas, même entre deux Silex. Sans allié éligible : refus sans dépense. Couche
  transmise dans les instantanés (reconnexion).
- Nouveau ciblage `ALLIE_AUTRE` (Contre-jour). IA : `plan_protection()` (alliés exposés, zone
  qui couvre au moins deux alliés, Cristallisation quand les boucliers cumulés atteignent 900).
  Mesure IA contre IA : environ 600 de bouclier par tour en 1v1, 1 240 en 5v5.

### Kinnik — Contrôle · Glyphes et pièges (ordre 80)

| Touche | Sort | PA | PO | LDV | Limite | Effet |
|---|---|---:|---|---|---|---|
| 1 | Coup de pinceau | 3 | 1–5 | oui | 2/tour | 304–352 dégâts |
| 2 | Rouge vif | 4 | 1–5 | oui | relance 2 | glyphe rouge (spirale), 400 dégâts aux ennemis, 2 tours |
| 3 | Bleu profond | 3 | 1–5 | oui | relance 3 | glyphe bleu (ondes), tente de retirer 2 PM aux ennemis, 2 tours |
| 4 | Jaune solaire | 4 | 1–4 | oui | relance 3 | glyphe jaune (soleil), 352 PV aux alliés dont Kinnik, 2 tours |
| 5 | Nature morte | 3 | 1–5 | oui | 2/tour | piège d'une case, 448 dégâts au premier ennemi qui entre, 3 tours |
| 6 | Chef-d'œuvre | 5 | soi | non | relance 4 | active tout de suite tous les glyphes du lanceur |

- Arrondis : 19–22 (× 16 = 304–352), 25 (400), 28 (448, au plus près de 450), soin 22
  (× 16 = 352, au plus près de 350).
- Glyphes : losange de rayon 1 sur une case praticable libre ou occupée ; pulse au début du
  tour de chaque occupant concerné (pas à la pose, pas en traversant) ; expire au début du
  2e tour suivant du peintre, après son pulse. Le retrait de PM d'un même glyphe ne se cumule
  pas dans un même tour du touché (hors de son tour, il compte pour son prochain tour).
- Chef-d'œuvre : une activation par glyphe et par occupant concerné, dans l'ordre de pose ;
  ne consomme ni ne prolonge rien ; jamais les glyphes d'un autre Kinnik ni les pièges ; refus
  sans dépense sans glyphe.
- Piège : case libre sans autre piège du même poseur ; vérifié à chaque pas, poussée et
  arrivée de téléportation ; retiré avant le coup ; trajet arrêté si la cible meurt ; 3 tours
  du poseur. **Visible de son équipe seulement** : le serveur envoie à chaque joueur son propre
  instantané (`InstanceCombatMMO.pour_joueur`), sans les pièges adverses, et la case d'un piège
  adverse est masquée dans le lancer. Superposition entre équipes permise.
- Zones : identifiant, centre, rayon, couleur et motif (spirale, ondes, soleil, piège) envoyés
  et dessinés sous les personnages ; expiration au rythme du lanceur
  (`Entite.tours_commences`) ; nettoyées à la mort du lanceur. IA : `plan_peintre()`.
- Le comportement des zones du projet d'origine `sousou15/Rang` est identique à celui
  d'Arena : il a été étendu ici.

**Ordre de mise à jour** : API d'abord (`silex` et `kinnik` dans `CLASSES`), puis serveur de
jeu, sinon le serveur refuse de démarrer (comparaison des catalogues).

## Classe Zoeth (sans modèle 3D, version et protocole inchangés)

Sixième classe, **Dégâts · Mobilité** (`personnages/zoeth/`, ordre 60 ; Flambeur reste la
classe par défaut). 10 000 PV, 16 PA, 6 PM, 1 500 d'intensité, 10 % de critique, +25 % au
critique, Emprise et Entrave 1.

| Touche | Sort | PA | PO | LDV | Limite | Effet |
|---|---|---:|---|---|---|---|
| 1 | Flemme | 0 | soi | non | 1/tour, relance 3 | tous les PM restants deviennent des PA (1 pour 1) |
| 2 | En roue libre | 3 | 1–3 en ligne | oui | 1/tour | élan jusqu'à une case libre, arrêté par obstacles et occupants |
| 3 | Faux raccord | 2 | 1–2 | non | 1/tour | téléportation sur une case libre, par-dessus les obstacles |
| 4 | Dans ta face | 4 | 1 | oui | 2/tour | 480–544 dégâts |
| 5 | Dans le viseur | 4 | 2–5 | oui | 2/tour | 384–432 dégâts, viseur visible avant le tir |
| 6 | Dernière prise | 5 | 1 | oui | relance 3 | 656–752 dégâts, seulement après Flemme ce tour |

- Dégâts : tirage de base × 16 (1 500 d'intensité, puissance neutre), arrondi à l'entier le
  plus proche : 30–34, 24–27 et 41–47 donnent les fourchettes ci-dessus (sans critique ni
  résistance).
- Moteur : `EffetConversionPM` (nouvel effet), type `ELAN` dans `EffetDeplacement`, condition
  `apres_sort` dans `Sort` (vérifiée par `peut_lancer`, donc avant toute dépense). Le marqueur
  de Dernière prise est le lancer de Flemme dans `lancers_ce_tour` : propre au lanceur, vidé à
  la fin de son tour, déjà transmis dans les instantanés (reconnexion). Les PA en plus ne passent
  pas au tour suivant (remise au maximum en fin de tour).
- IA : `IaTactique.plan_mobilite()` (déclenché par les effets, pas par les noms) compare
  « marcher puis convertir » et « convertir puis élan ou téléportation », lance Dernière prise
  dès qu'elle est possible, et ne boucle pas sur Flemme.
- Sans GLB : figure provisoire turquoise en combat, illustration 2D dans les menus. Un modèle
  ajouté plus tard dans `chemin_scene` passe devant automatiquement.
- Images et icônes **provisoires** (`illustrations/`, `icones/`, `ui/portraits/zoeth.png`),
  FX provisoires dans `personnages/zoeth/vfx/`.
- Backend : `zoeth` ajouté à `CLASSES` (même version de catalogue). **Mets à jour l'API avant le
  serveur de jeu** : le serveur compare son catalogue à celui de l'API au démarrage et refuse de
  démarrer s'ils diffèrent.

## Écran de connexion animé (version et protocole inchangés)

L'ancien écran de connexion (panneau central, théâtre, en-tête, barre d'état, textes sur
l'API) est remplacé, dans le jeu même, par la maquette A :

- Le Lieur respire en boucle (`ui/connexion/attente.ogv`, 6 s, sans son) ; logo et champs
  flottent à droite sur une ombre progressive. Champs « Adresse e-mail » et « Mot de passe »
  (œil pour afficher ou masquer), « Rester connecté », bouton « Se connecter », liens
  « Mot de passe oublié ? » et « Créer un compte ».
- En haut à droite : son (coupe / rétablit, réglage `muet` des Paramètres), pause des
  animations, fermer (confirmation « Quitter Rang Arena ? »). La pause arrête tout décodage
  vidéo : aucun lecteur n'est créé, même pour la cinématique ; le choix est gardé
  (`animations_connexion` dans `user://options.cfg`).
- Après une connexion réussie à la main : le formulaire s'efface (0,5 s), la cinématique du
  jugement (`jugement.ogv`, 5,1 s, avec son ; la musique s'efface pendant le film) se joue
  pendant le chargement des personnages, puis une lueur chaude laisse place à l'accueil par
  un court fondu. Échap passe le film. Si les personnages arrivent après le film, une petite
  mention « Chargement… » reste sur la dernière image ; le film n'est jamais attendu plus de
  sa durée + 3 s. Une session reprise (« Rester connecté ») ouvre l'accueil directement,
  sans film ; une partie à reprendre, un salon ou un combat restent prioritaires.
- Une erreur reste sur le formulaire, sous le champ concerné, sans cinématique.
- « Mot de passe oublié ? » envoie l'adresse saisie à `POST /api/v1/auth/forgot-password`
  et affiche un message générique. « Créer un compte » affiche « pas encore disponible » :
  le formulaire d'inscription (pseudo, mot de passe) n'est pas encore dessiné.
- Réglages du serveur et de l'API depuis cet écran : touche **F10**.
- Médias : `ui/connexion/lieur.png`, `attente.ogv`, `jugement.ogv` (Theora/Vorbis).
- Nouveau test : `tests/connexion_test.tscn` (dans `lancer_tests.sh`).

## Mise à jour 0.8.6 — infobulles des sorts à la création

- Création de personnage et « Couleurs de … » : chaque ligne des sorts de classe se survole
  (léger fond doré) et montre l'infobulle de sort du Grimoire et du combat, calculée sur les
  caractéristiques de base de la classe (Alt pour les détails). Le réglage « Infobulles de
  sorts » des Paramètres est respecté.
- Protocole, API et base inchangés.

## Mise à jour 0.8.5 — bilan, couleurs, amis, places libres du salon

Protocole **8**, API et base de données inchangées (backend 0.6.6).

- **Bilan de fin de combat** (`ui/commun/bilan.gd`) : remplace l'ancien tableau. Fenêtre
  dimensionnée de 1 à 5 joueurs par équipe, coupe dorée ou argentée (`trophee.gdshader`),
  une icône colorée par statistique (dégâts infligés, soins, dégâts reçus, boucliers), têtes
  de classe (`ui/portraits/`), bouton « Retour au salon ».
- **Médaillon VS** : verre en cristal (`ui/commun/cristal.gdshader`).
- **Couleurs** (Création) : « Aléatoire » et « Réinitialiser » deviennent des boutons-icônes
  en haut du panneau, « Mes personnages » un chevron, « Enregistrer » au style de Jouer.
- **Menu amis** : icônes au trait, survol des lignes (`ui/amis/survol.gd`), liste revue.
- **Places libres du salon** : au survol, bordure blanche plus épaisse, « + » et texte en
  blanc, infobulle « Inviter un ami » ; un clic ouvre le menu Amis sans quitter le salon (il
  reste ouvert si on reclique). Sans compte (mode local), elles restent inertes.
- Tests : `tests/ui_arena.tscn` (démo des écrans, Espace pour avancer en mode graphique) est
  lancé par `tests/lancer_tests.sh` et vérifie aussi les places libres.

## Mise à jour 0.8.4 — nouveau logo

- Logo doré « Rang Arena » dans l'en-tête de tous les écrans (`ui/rang/logo.png`, 337 × 144
  affiché en 168 × 72, avec mipmaps pour rester net). Fond détouré : les contre-formes (R, A,
  trou de la palette) sont transparentes, les creux sculptés des lettres restent pleins.
- Protocole, API et base inchangés.

## Mise à jour 0.8.3 — zoom, infobulles, couleurs, historique rapide

Protocole **8**, API et base de données inchangées (backend 0.6.6).

- **Zoom du combat** (`vue/zoom_camera.gd`) : la molette zoome sous la souris, de 100 à
  200 %, avec une transition douce ; le bouton central maintenu déplace la vue quand on a
  zoomé. La vue ne dépasse jamais le plateau entier et revient à la vue complète à 100 %.
  Le fond du théâtre zoome moins vite que le plateau (profondeur). Aucun bouton à l'écran.
- **Fiche de caractéristiques** : au survol d'une tuile, une infobulle donne le nom de la
  caractéristique, à quoi elle sert (d'après les règles du combat) et, s'il y en a un,
  l'origine du bonus ou du malus. Elle s'ouvre sous la tuile, au-dessus pour la dernière
  rangée, alignée à droite pour les deux dernières colonnes.
- **Couleurs** : `#FFFFFF` veut dire « couleur d'origine du modèle » ; un blanc choisi est
  donc enregistré en `#FEFEFE`, identique à l'œil. Le shader de teinte garde les couleurs
  claires vraiment claires. Le noir était déjà possible.
- **Historique rapide** : depuis la 0.8, lire une fiche de classe chargeait aussi son modèle
  3D (12-13 Mo), à chaque ligne de l'historique (2 à 3 s par affichage, plus les requêtes
  l'une après l'autre). Les fiches de classe sont gardées en mémoire
  (`CatalogueArena`), le modèle n'est chargé qu'à l'affichage (`chemin_scene` dans
  `classe.tres`), les requêtes partent ensemble et changer de page ne recharge que la liste
  des parties. Mesuré en local : environ 0,1 s au lieu de 7 s pour les données, 12 ms au lieu
  de 5 s pour construire la page. Le serveur de jeu démarre aussi plus vite (il ne charge
  plus les modèles). Toutes les parties restent enregistrées (elles servent aux
  statistiques) ; l'historique est paginé par 7.

## Mises à jour 0.8.0 à 0.8.2 — modèles 3D, animations et effets des sorts

Protocole **8**, API et base de données inchangées (backend 0.6.6). Détails techniques et
réglages dans [`INTEGRATION_FX.md`](INTEGRATION_FX.md).

- **0.8.0 — Lieur, Siphon et Farba en 3D.** Modèles GLB exportés de Blender 4.3 avec un
  squelette Mixamo (24 animations chacun : repos de classe et de combat, marche, coup reçu,
  soin, mort, défaite, victoire, poussée, attraction, téléportation et un clip par sort). Au
  menu, le personnage joue `idle_classe` ; en combat `idle_combat`, la marche et le clip du
  sort lancé. `rang_fx/repere.gd` pose des points d'attache sur le squelette (mains, tête,
  poitrine, sol…) et place les repères charge / départ / impact de `rang_fx/sorts.json`
  (30 images/s). Couleurs : un masque PNG par classe et `rang_fx/teinte.gdshader` pour les
  cinq zones (`color_1` à `color_5`), transmises par le serveur en combat. Les effets de sorts
  sont dessinés à l'écran (`rang_fx/sort_combat.gd`, `rang_fx/reference.gdshader`) ; une file
  côté client cale chiffres, glissades et morts sur l'impact, sans toucher au serveur.
- **0.8.1 — Flambeur en 3D.** Même principe ; ses six sorts utilisent des maillages animés
  image par image (`rang_fx/flambeur/*.res`, lus par `rang_fx/flambeur/feu.gd`), placés dans
  le monde 3D.
- **0.8.2 — rangement.** Version 0.8.2, nouveautés de l'accueil, documentation, message
  d'aide de `lancer_serveur.ps1` sans chemin personnel, `.gitattributes` pour stocker les
  modèles (`.glb`) et les effets (`.res`) avec Git LFS.
- Le Lumpen garde pour l'instant son ancienne silhouette.

Test des effets : `godot --headless --fixed-fps 30 --quit-after 1700 --path . res://tests/integration_fx.tscn -- --sans-compte`
(message attendu : `INTEGRATION FX OK`).

## Correctif 0.6.7.1 — présence des amis après une reconnexion

Protocole **8** et API inchangés ; le serveur de jeu est à mettre à jour.

- **Client** : quand le compte se reconnecte alors que la connexion au serveur de jeu est
  restée ouverte (dans un salon ou en combat), la présence des amis était vidée et jamais
  renvoyée : tous les amis paraissaient hors ligne. Le client redemande maintenant la liste
  au serveur (`amis_maj`).
- **Serveur** : si l'API ne répond pas au moment où un joueur arrive, la lecture de ses amis
  est retentée toutes les 5 s (3 fois au plus) au lieu d'être abandonnée.

## Mise à jour 0.6.7 — accueil, fiche de caractéristiques, paramètres du combat

Le protocole reste **8** et l'API ne change pas (0.6.6 suffit) : un client 0.6.6 et un
client 0.6.7 jouent ensemble.

- **Accueil** : barre du personnage en bas à gauche, comme dans Mes personnages (liseré de
  la couleur de la classe, nom, classe, rôles, PV) avec deux boutons icônes :
  **Caractéristiques** et **Changer de personnage** (infobulles). Le socle s'éclaire de la
  couleur de la classe (halo et anneau), des poussières flottent dans le faisceau et le
  personnage respire doucement. À droite : la pastille « N amis en ligne » (ouvre la liste
  d'amis), le panneau **Jouer** (Salon entre amis en grand bouton à coins coupés,
  Entraînement contre l'IA, Préparer mes sorts, Historique), puis deux cartes :
  **Dernière partie** (résultat, mode, tours, date relative avec la date exacte en
  infobulle, dégâts, équipes ; un clic ouvre l'historique) et **Ton compte** (anneau de
  victoires, parties, V/D/N, classe la plus jouée). En haut à gauche, les **Nouveautés** de
  la version ; « Voir tout » liste celles des versions précédentes. Sans compte (mode
  local) : seulement Jouer et Nouveautés. Les cartes viennent des routes existantes
  (`/matches`, `/statistics/me`, `/statistics/me/classes`), pas plus d'une fois toutes les
  20 s.
- **Fiche de caractéristiques** (touche C au menu, bouton Caractéristiques en combat) : en-tête
  avec le portrait rond, le nom, la classe, les rôles et les PV, puis une tuile par
  caractéristique en trois groupes (Ressources, Offensive, Défense et contrôle) : le total en
  grand, la base en dessous et, en combat, le bonus ou le malus en pastille verte ou rouge
  dont l'infobulle donne l'origine (sort · lanceur · valeur). Échap, C ou ✕ la ferment ; en
  combat, un clic à côté aussi.
- **Paramètres du combat** : même fenêtre que le menu (code commun dans
  `ui/commun/fenetre_parametres.gd`), onglets Audio / Graphismes / Commandes / Combat, avec
  « Le combat continue » sous le titre. L'onglet Combat regroupe l'opacité du chat, les
  effets au-dessus des personnages, leurs durées, les infobulles de sorts et les sons du
  tour. La fenêtre reste ouverte après Appliquer.
- **Carte des effets en combat** : fermée par défaut, elle s'ouvre au clic sur un portrait de
  la timeline (un second clic sur le même portrait ou ✕ la ferme ; le ◇ a disparu). Elle se
  cache pendant que la fiche de survol d'un combattant est affichée, au lieu de la recouvrir.
- Correctif : au menu, une touche capturée dans Commandes n'écoutait plus après coup.

## Mise à jour 0.6.6 — écrans refaits (personnages, grimoire, salons, salle, historique, paramètres)

Le protocole reste **8** : un client 0.6.5.x et un client 0.6.6 jouent ensemble. Pour les
statistiques par classe de l'historique, mets l'API à jour en **0.6.6**
(`GET /statistics/me/classes`, sans migration) ; avec une API plus ancienne, l'historique
fonctionne et la section « Par classe » indique qu'elle est indisponible.

- **Mes personnages** : cartes avec le portrait en fond ; la carte choisie est plus grande,
  liserée d'or, avec ses rôles ; « Créer un personnage » et le nombre d'emplacements libres.
  En bas, une barre : nom, classe, rôles, PV, **corbeille** (infobulle « Supprimer »,
  confirmation), **cercle chromatique** (Couleurs), **grimoire** (Sorts) et un grand bouton
  **JOUER** à coins coupés. Poussières dorées dans le faisceau du projecteur.
- **Grimoire** : sorts de classe à gauche (« Toujours équipés »), sorts communs en cartes à
  droite (badge ✓ et sa touche quand il est placé). En bas, la barre de sorts telle qu'en
  combat : les 6 sorts de classe puis 4 cases pour les sorts communs (touches 7 à 0) ; un clic
  sur une case pleine la vide, un clic sur un « + » la vise. **Enregistrer** reste grisé
  (« Choisis encore N sorts ») tant que les 4 ne sont pas choisis ; pastille « Modifications
  non enregistrées ». L'infobulle est **celle du combat**, calculée sur les caractéristiques
  de base de la classe. Pas de changement de personnage depuis le grimoire.
- **Infobulle des sorts** : le cadre doré `cadre.png` est retiré, le style plat classique est
  utilisé partout, en combat aussi.
- **Icônes de sorts** : les 36 icônes sont recadrées sur leur dessin (les cadres incrustés
  étaient coupés à droite ou collés aux bords) et reçoivent un cadre uniforme, couleur de la
  classe ou doré pour les sorts communs, en 160 × 160 px (les originaux restent dans
  l'historique git, tag `v0.6.5.2`).
- **Salons** : l'illustration du théâtre est gardée, sans l'inscription « Salons privés ».
  Boutons **Créer** et **Rejoindre** à coins coupés, lueur chaude au survol de chaque
  guichet, bouton **Coller** dans le champ du code, pastille « N amis en ligne » qui ouvre le
  menu Amis, globe des **paramètres réseau**. L'entraînement contre l'IA n'est plus sur cette
  page : il reste dans l'accueil.
- **Salle d'attente, face à face** : une équipe sur chaque bord avec de grandes cartes
  illustrées (couronne de l'hôte, badge VOUS, état Prêt / En attente / Résultats /
  Déconnecté, joueur déconnecté grisé). Au centre : le code (clic = copier), le médaillon
  **VS** avec le format en direct (3 v 3), **Prêt**, **LANCER LE COMBAT** avec la raison écrite
  quand il est grisé (« En attente : Luna pas prêt · Taboun déconnecté »), la discussion
  (noms aux couleurs des équipes), Changer d'équipe et Quitter le salon.
- **Historique, façon LoL** : à gauche Compte / Personnage, anneau du taux de victoire,
  V / D / N, dégâts infligés et subis, soins, puis chaque classe (parties, % de victoires,
  barre). À droite, une ligne par partie : bande bleue (victoire), rouge (défaite) ou grise
  (annulée), mode (Entraînement, Duel · 1v1, Équipes · 5v5), date relative (« il y a 3
  jours », date exacte en infobulle), personnage, dégâts avec barre, soins et les deux équipes
  en miniatures. Pages ‹ › de 7 parties.
- **Paramètres en fenêtre par-dessus le jeu** (comme LoL), depuis n'importe quel écran :
  onglets à gauche (Audio, Graphismes, Commandes, Général), curseurs dorés, interrupteurs,
  listes sombres, touches en keycaps (clic → « Appuie… »), noms de touches en français
  (Échap, Espace…), test réseau avec pastille d'état, compte et « Se déconnecter ».
  **Annuler**, **×** ou **Échap** ferment sans rien garder ; **Appliquer** s'allume dès qu'un
  réglage change (pastille « Modifications non enregistrées ») ; **Réinitialiser** remet les
  réglages par défaut sans toucher au réseau. La fenêtre rouvre sur le dernier onglet.
- **Barre d'état** : pastille de couleur devant le compte et le serveur de jeu (vert connecté,
  orange en cours avec clignotement, rouge déconnecté, gris hors ligne ou mode local).
- Composants partagés dans `ui/commun/` : `BoutonJouer` (coins coupés, reflet au survol,
  compatible avec le chargement dans les boutons), `IconeVectorielle` (corbeille, coller,
  copier, couronne, globe, cercle chromatique…), `PastilleEtat`, `Poussieres`, `MedaillonVS`,
  et dans `StyleModerne` : panneaux de jeu, interrupteurs, curseurs, listes, champs, infobulles.

## Mise à jour 0.6.5.2 — nouveau logo et icônes dorées

Images seulement (plus la position du logo dans l'en-tête) : protocole **8**, compatible avec
les clients 0.6.5 et 0.6.5.1.

- Nouveau logo **RANG ARENA** sur fond transparent, entier et avec de la marge : lettres
  dorées, « ARENA » entre deux filets, gemme magenta sur un rameau. L'ancien logo avait un
  fond violet incrusté et était coupé en bas.
- Neuf icônes redessinées dans un même style (dégradé doré, contour sombre, ombre légère,
  fond transparent, marges) : `accueil`, `persos`, `amis`, `sorts`, `salons`, `ia`, `livre`,
  `reglages`, `sortie`. L'ancienne icône Accueil était rognée sur les côtés.
- Les fichiers du jeu sont à environ deux fois leur taille d'affichage (icônes 64 px, logo
  136 px de haut) pour rester nets sans scintillement ; les originaux en grand sont livrés
  à part.

## Mise à jour 0.6.5.1 — fenêtres au style moderne

Aucun changement réseau ni backend : le protocole reste **8**, un client 0.6.5 et un client
0.6.5.1 jouent ensemble.

- Toutes les fenêtres du menu prennent le style de l'accueil et de la création : panneau
  sombre translucide, coins arrondis, bordure dorée fine, filet lumineux, titre et détail
  sobres, boutons plats. L'action dangereuse (Quitter, Supprimer, quitter sans enregistrer)
  est en rouge discret.
  - Confirmations : « Quitter sans enregistrer ? », quitter le jeu, supprimer un personnage.
  - Adversaire d'entraînement : cartes de classe arrondies qui s'éclaircissent, se soulèvent
    et prennent une bordure dorée au survol.
  - « Choisir un personnage » (rejoindre un ami) : mêmes lignes que Mes personnages.
  - Invitation reçue d'un ami : popup moderne, temps restant en fine barre dorée.
- Style partagé dans `ui/commun/style_moderne.gd` (`StyleModerne`), réutilisable hors du menu.
- Fonctionnement inchangé : Échap, Rester, Quitter, chargement dans les boutons.
- Gardent l'ancien style pour l'instant : la fiche Caractéristiques (aussi utilisée en combat)
  et les pages Salons, Sorts, Paramètres, Historique et Connexion.

## Mise à jour 0.6.5 — interactions du menu et nouvel accueil

Aucun changement réseau ni backend : le protocole reste **8** et l'API **0.6.3** convient.

- **Échap** ne change plus jamais de page dans le menu : il ferme seulement la fenêtre ouverte
  (confirmation, adversaire d'entraînement, choix du personnage, menu Amis ; la fiche
  Caractéristiques se ferme elle-même). En combat, rien ne change.
- **« Quitter sans enregistrer ? »** (Rester / Quitter) quand on quitte la création (classe,
  nom ou couleurs modifiés), les couleurs d'un personnage ou les sorts communs non
  enregistrés, par n'importe quel chemin : retour, Annuler, onglets. Rien n'est demandé si
  rien n'a changé. Quitter rend les sorts communs d'origine.
- **Confirmation avant de quitter le jeu** (bouton Quitter de l'en-tête).
- **Chargement réutilisable** (`ui/commun/`) : une fiole blanche au trait qui se remplit d'un
  liquide ondulé.
  - `EcranChargement` : plein écran noir, texte modifiable en cours de route. Il bloque les
    clics tout de suite mais n'apparaît qu'après 0,3 s, avec un fondu. Utilisé pour la
    connexion au compte, le chargement des personnages, la création ou l'entrée dans un
    salon, le lancement de l'entraînement, le passage salon → combat (hôte) et la reprise
    d'une partie.
  - `IndicateurChargement` : petite fiole dans un bouton, grisé avec un texte d'attente
    (« Création… »), sans double clic possible. Utilisé pour la création, les couleurs, les
    sorts, la suppression, la connexion, l'ajout d'ami, la déconnexion et le test réseau.
- **Erreurs à côté du champ** (`ErreurChamp`) : nom du personnage, email et mot de passe,
  code du salon, tag d'ami, adresse et port. Le champ prend un liseré rouge ; l'erreur
  s'efface dès qu'on le modifie.
- **Notifications** (`Notifications`, en haut à droite) pour les confirmations et les erreurs
  sans champ. La barre du bas ne montre plus que l'état du compte et du serveur de jeu.
- **Nouvel en-tête commun** : logo, onglets à icônes dorées soulignés en or (Personnages reste
  actif pendant la création, Salons dans un salon), Amis, Paramètres, puis Quitter.
- **Accueil** : le personnage sur son podium à gauche, sous un faisceau de lumière, avec son
  nom, sa classe, Caractéristiques et « Changer de personnage ». À droite, le panneau
  **Jouer** : Salon entre amis, Entraînement contre l'IA, Préparer mes sorts et Historique
  (compte). Au survol, les boutons s'éclaircissent, leur halo grandit et un reflet les
  traverse. Les autres pages gardent leur style ; le salon sera revu avec le matchmaking.

## Mise à jour 0.6.4 — personnages et création façon Dofus

Aucun changement réseau ni backend : le protocole reste **8** et l'API **0.6.3** convient.

- **Mes personnages** (onglet Personnages) : la liste de tes personnages à gauche, et à droite
  la scène — rideau de théâtre fermé, projecteur et **îlot flottant** de la classe avec le
  personnage dessus. Boutons Jouer, Sorts, Couleurs et Supprimer (compte). Sans personnage,
  l'onglet ouvre directement la création. Le compteur suit la limite du compte (10).
- **Création** : les classes en bas (têtes rondes), le personnage au centre, ses six sorts et
  son nom à droite (le dé propose un nom). Éditeur de couleur complet à gauche : 5 zones,
  carré saturation/luminosité, teinte et code HEX, Aléatoire, Réinitialiser, aperçu en direct.
  Le même écran sert à **modifier les couleurs** d'un personnage existant (classe et nom fixes).
- La classe d'un personnage existant **ne change plus** quand on clique une autre classe,
  y compris en mode sans compte (avant, le personnage local changeait de classe en gardant
  son nom).
- **Îlots 3D** : nouveau groupe « Îlot » dans `classe.tres` (voir Modèles 3D). Tant qu'une
  classe n'a pas son modèle d'îlot, un îlot générique 3D teinté aux couleurs de la classe
  s'affiche. Le rideau est une image provisoire (`ui/rang/scene/rideau.webp`), remplaçable.
- Glisser à la souris sur la scène fait tourner l'îlot et le personnage.

## Mise à jour 0.6.3 — amis, présence et invitations

Le protocole passe à **8** : mettre à jour le serveur et tous les clients ensemble. Le backend doit
être en **0.6.3** (migration `0003`, appliquée par `alembic upgrade head`, comme au démarrage de
l’API).

- **Connexion permanente** : dès la connexion au compte, le client se connecte au serveur de jeu
  (ticket de l’API). Au menu, une coupure n’affiche qu’un indicateur discret dans la barre d’état
  (« Serveur de jeu · reconnexion… (tentative N) ») ; le bandeau plein écran reste réservé au salon
  et au combat. Si le serveur de jeu est arrêté, personnages, historique et amis restent
  utilisables par l’API.
- **Liste d’amis** : icône silhouette dans l’en-tête. Le **+** ajoute un ami par `Nom#0042`,
  la **cloche** affiche les demandes reçues (pastille avec le nombre), le **⋯** d’une ligne
  propose de retirer l’ami. Les notifications d’amitié ne s’affichent que dans ce panneau.
- **Statuts** : En ligne (rond vert), En salon (rond vert + « En salon »), En combat (épées
  vertes), Hors ligne (gris).
- **Invitations** : uniquement entre amis, vers son propre salon (créé automatiquement si besoin),
  valables 60 s. Rejoindre fait choisir le personnage puis entrer dans le salon.
- Règles des demandes (API) : une demande en attente par paire, demandes croisées = amitié
  directe, refus sans délai d’attente, 30 demandes par heure. Pas de blocage pour l’instant.

## Mise à jour 0.6.2

Le protocole passe à **7**. Fermer les clients et terminer les combats avant de remplacer le serveur. Conserver les deux dépôts côte à côte. Le backend 0.6.1 et le schéma SQL restent inchangés.

Avec le profil Docker déjà configuré, exécuter dans `rang-arena-backend` la commande `docker compose --profile jeu up -d --build --wait jeu`. Le service jeu écoute sur UDP 7777. Éviter de lancer une seconde instance du serveur sur ce port.

Dans `rang-arena`, utiliser `.\lancer_client.ps1 -Godot $godot`. Le premier lancement vérifie les ressources et demande un import à Godot. Les lancements suivants comparent la liste des fichiers, leur taille et leur date de modification ainsi que l’exécutable. Le lanceur vérifie le cache des classes et les sorties des fichiers .import. Un verrou par projet sérialise les contrôles des lanceurs PowerShell. L’éditeur Godot lancé séparément ne prend pas ce verrou. L’option `-ForceImport` relance la passe d’import sans effacer le cache. En cas d’échec, le client reste fermé et le script indique le journal temporaire.

### En combat

- Entrée active la saisie ou envoie le message. Échap quitte la saisie. Général mélange les événements et les deux canaux autorisés. Équipe limite les échanges aux alliés. Combat affiche uniquement les événements. Déplacer le panneau par le bord supérieur et le redimensionner par le coin inférieur droit.
- Les messages libres sont limités à 160 caractères, espacés de 600 ms et conservés localement dans la limite de 200 messages. La reconnexion récupère uniquement les 500 derniers événements numérotés du combat en cours. Aucun historique de discussion n’est envoyé à l’API.
- Cliquer sur un portrait pour suivre ses effets, puis recliquer pour revenir au personnage local. Survoler les icônes pour voir les sources et durées. Au-delà de sept groupes, ouvrir la grille avec +N ou la molette.
- C ouvre les caractéristiques, G le grimoire en lecture seule. Alt affiche les détails des sorts. Ctrl+F affiche la latence. Échap annule la sélection ou ferme la fenêtre active avant d’ouvrir le menu. Le combat continue pendant les réglages.
- Le menu permet de régler les alertes sonores de début et de fin de tour, les effets, l’opacité, les commandes, les graphismes et le son. Quitter ferme le client après confirmation. Les règles de reprise restent en vigueur.

Les tests réseau s’exécutent sous Linux avec `COMPLET=1 bash tests/lancer_tests.sh` puis `bash tests/reprise_ui.sh`. Pour vérifier l’interface avec un affichage graphique, définir RANG_CAPTURES sur un dossier existant et lancer `godot --path . res://tests/captures_combat.tscn -- --sans-compte`.

## Installation sous Windows (API + jeu)

Prérequis : Godot 4.7.2 (`Godot_v4.7.2-stable_win64.exe`), Docker Desktop (conteneurs Linux, WSL 2), Git facultatif.
Place les deux dépôts côte à côte, par exemple `C:\RangArena\rang-arena` et `C:\RangArena\rang-arena-backend`.

**1. API et base de données** (PowerShell, dans `rang-arena-backend`) :

```powershell
Copy-Item .env.example .env          # seulement la première fois
docker compose up -d --build --wait
docker compose exec api python -m scripts.seed   # comptes joueur1..joueur10@rang.test
```

Swagger : http://localhost:8000/docs · emails de validation : http://localhost:8025.
Mot de passe des comptes de démonstration : `RangTest123!`. Un vrai compte se crée dans Swagger
(`POST /auth/register` puis le lien du mail dans Mailpit), voir le README du backend.
Une base déjà en 0.5 est migrée automatiquement au démarrage (`alembic upgrade head`).

**2. Projet Godot** pour un serveur lancé manuellement ou un lancement depuis l’éditeur. Importe `rang-arena\project.godot` dans Godot et attends la fin de l’import.

**3. Serveur de jeu** (PowerShell, dans `rang-arena`) :

```powershell
$godot = "C:\chemin\Godot_v4.7.2-stable_win64.exe"
.\lancer_serveur.ps1 -Godot $godot
```

Le script donne au serveur l’adresse de l’API (`-Api`, par défaut http://127.0.0.1:8000) et la clé
serveur par l’environnement : `RANG_SERVER_KEY` doit valoir `SERVER_API_KEY` du `.env` du backend
(sinon la clé de développement du `.env.example` est utilisée). Au démarrage, il vérifie que
l’API décrit les mêmes classes et sorts que le jeu. Si PowerShell bloque le script :
`Set-ExecutionPolicy -Scope Process Bypass`.

Variante Docker : `docker compose --profile jeu up -d --build --wait` dans `rang-arena-backend`
construit et lance aussi le serveur de jeu (UDP 7777 sur 127.0.0.1).

**4. Clients** : F5 dans Godot, ou `.\lancer_client.ps1 -Godot $godot` pour chaque client
supplémentaire. **Un compte par client** : connecte chaque fenêtre à un compte différent
(joueur1, joueur2…). Une connexion au même compte depuis une autre fenêtre reprend sa place.

## Lancer sous Ubuntu

```bash
cd rang-arena-backend && cp -n .env.example .env && docker compose up -d --build --wait
docker compose exec api python -m scripts.seed
cd ../rang-arena
export RANG_SERVER_KEY=rang-local-result-key-not-for-production-2026   # = SERVER_API_KEY du .env
~/apps/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . -- --serveur
~/apps/godot/Godot_v4.7.2-stable_linux.x86_64 --path .            # un client par compte
```

Options du serveur : `--port=7777`, `--api=http://…` (ou `RANG_API_URL`), `--donnees=user://…`
(dossier des résultats en attente). Options du client : `--port=`, `--api=`.

## Jouer

1. **Connexion** avec l’email et le mot de passe du compte. « Se souvenir de moi » garde la session
   sur ce poste (jeton de renouvellement en clair dans `user://sessions`, provisoire jusqu’au lanceur).
2. **Personnages** : jusqu’à 10 par compte. Choisis une classe, un nom (3 à 20 lettres, chiffres,
   - ou _, unique) puis **Créer**. La classe et le nom ne changent plus ensuite.
   **Couleurs** : 5 couleurs enregistrées ; la couleur 1 teinte le modèle (les autres serviront aux
   futures zones de matériau, cercle chromatique de la barre). **Grimoire** (icône du livre) :
   4 sorts communs ; la barre suit l’ordre fixe (6 sorts de classe puis les 4 communs).
   La **corbeille** supprime le personnage après confirmation.
3. **Salons** : adresse et port du serveur dans Paramètres → Général (ou le globe en bas à
   droite des Salons). Crée un salon, donne le code (bouton Coller pour celui reçu), prêts,
   lancement par l’hôte. **Entraînement** (Accueil) : choix de la classe adverse.
4. **Historique et statistiques** (Accueil) : parties du compte, victoires, défaites, nuls, dégâts,
   soins, pour le compte et pour le personnage choisi, et par classe. Les entraînements
   apparaissent dans l’historique mais pas dans les statistiques.
5. **Paramètres** (roue dentée de l’en-tête) : fenêtre par-dessus l’écran en cours.

Les règles de la 0.4 sont inchangées : pas d’abandon, aucun joueur retiré pour une déconnexion,
reconnexion automatique, reprise après fermeture du jeu, résultats consultés indépendamment.

## Comptes et sécurité (0.6)

- Le client ne transmet au serveur de jeu qu’un **ticket** : code aléatoire à usage unique valable
  60 s, demandé à l’API avec la session du compte. Le serveur le fait valider par l’API
  (`X-Server-Key`) et obtient l’identité du compte. Ni mot de passe ni jeton d’API ne passent par ENet.
- Le personnage (classe, sorts, couleurs) est lu par le serveur dans l’API, à l’entrée au salon puis
  au lancement : un client ne peut ni utiliser le personnage d’un autre compte, ni modifier ses sorts.
- Une seule session par compte sur le serveur : un compte ne joue qu’une partie à la fois.
- Les reconnexions utilisent le jeton de reprise de la session, sans repasser par l’API : une coupure
  de l’API ne gêne pas une partie en cours.
- Résultats officiels : le serveur les écrit sur disque (`user://serveur_<port>/attente`) puis les
  envoie à l’API, en réessayant (même UUID, même contenu) jusqu’à acceptation. Un combat interrompu
  par l’arrêt du serveur est déclaré annulé au redémarrage (`journal/`). Un refus définitif est
  conservé dans `rejetes/`.
- La clé serveur ne quitte jamais le serveur : elle vient de l’environnement, pas du projet.
- **Avant Internet** : HTTPS pour l’API, chiffrement DTLS pour ENet et revue de sécurité.
  Aujourd’hui, tickets et jetons circulent en clair sur le réseau local.

**Mode développement sans compte** : `--sans-compte` sur le serveur et les clients
(`lancer_serveur.ps1 -SansCompte`, `lancer_client.ps1 -SansCompte`) rétablit le fonctionnement 0.4
(profils locaux, aucun résultat officiel). Il sert aux tests et ne doit pas être utilisé en partie réelle.

## Correctif 0.6.1.5

Le client distingue la connexion au compte de celle au serveur de jeu.
Une réponse tardive de la liste des personnages conserve le salon ou le combat en cours.
Le bouton « Menu principal » interrompt aussi la reprise au prochain démarrage.
Le protocole reste en version 6. Le backend 0.6.1 et sa base ne nécessitent aucune modification.
Les 24 icônes de classe sont dans `personnages/<classe>/icones`.

## Tests

Après import, lancer `bash tests/reprise_ui.sh` sous Linux. Deux clients ENet reprennent
leur session sur le port 7796, avec une réponse de personnages volontairement retardée.
Le test utilise des dossiers temporaires et simule la connexion au compte.
Pour vérifier la pile complète, lancer également le test avec l’API réelle ci-dessous.

```bash
GODOT=~/apps/godot/Godot_v4.7.2-stable_linux.x86_64 ./tests/lancer_tests.sh   # sans API
GODOT=~/apps/godot/Godot_v4.7.2-stable_linux.x86_64 ./tests/e2e_comptes.sh     # avec l'API lancée et le seed
```

Résultats détaillés : `tests/RESULTATS.md`.

## Hébergement

Le serveur Godot est autoritaire : il valide les actions, le placement, les tours, les coûts, les portées et les effets. Plusieurs salons peuvent exister sur le même serveur.
Sur un LAN, les amis utilisent l'IP locale du serveur (Paramètres → Général) et l’adresse de l’API.
Ce prototype n'est pas durci pour une exposition publique et n'a pas été testé sur Internet.

## Modifier le contenu sans réécrire le moteur

| Besoin | Ressource |
|---|---|
| Statistiques et sorts de classe | `personnages/<id>/classe.tres` |
| 30 sorts de classe | `personnages/<id>/sorts/*.tres` |
| 6 communs | `donnees/sorts/*.tres` |
| Icônes de sorts (provisoires) | `ui/rang/art/` et `assets/*.svg`, champ `icone` |
| Portraits | Champ `portrait` de la classe |
| Plan 21 × 21, A/B placement, # obstacle, . sol | `donnees/grand_theatre.tres` |
| Fond peint | `assets/theatre.png` |
| Rideau des écrans Personnages et Création | `ui/rang/scene/rideau.webp` |
| Îlot de classe (modèle 3D) | Champ `scene_ilot` de la classe |
| Plateforme et obstacles 3D | `vue/decor.gd`, `vue/plateau.gd` |
| Animation / son de réception | `vue/entite_vue.gd` |
| Réseau et salons | `arena/reseau.gd` |
| Catalogue et choix des sorts communs | `arena/catalogue.gd` |

### Modèles 3D

Chaque sous-dossier de personnages contient une classe.tres détectée au lancement. Pour créer une classe, ajoute une fiche avec un identifiant de dossier unique, son ordre, son rôle, ses six sorts et ses trois textures. Les références Godot doivent viser les nouvelles ressources. Le serveur et les clients doivent avoir les mêmes fiches. Garde flambeur comme classe par défaut.

Dans illustrations, portrait.webp est la carte de sélection, miniature.webp sert au combat et illustration.webp est la silhouette de secours sur le socle. Les champs correspondants sont portrait_selection, portrait et illustration.

Pour le Lieur, dépose le GLB dans personnages/lieur/modeles puis glisse-le dans le champ Scene de classe.tres. Utilise une racine Node3D simple avec un AnimationPlayer descendant. Une scène .tscn peut également assembler le modèle et des bibliothèques d’animations externes. Le dossier animations sert au rangement, les clips doivent être reliés au lecteur. Place les pieds à Y=0, face à +Z. Règle séparément taille, rotation en degrés et position dans les groupes Accueil et Combat.

Le menu cherche idle_classe, puis idle_combat, puis laisse la pose statique. Glisse la souris sur le modèle pour le tourner. Sans modèle, une illustration apparaît sur le socle (accueil) ou sur l'îlot (Personnages, Création) et un mannequin coloré sert en combat.

**Couleurs du personnage sur le modèle** : nomme les matériaux du GLB `couleur_1` à
`couleur_5` ; les écrans Personnages et Création leur appliquent les couleurs du personnage
(aperçu en direct). Un modèle sans ces matériaux s'affiche tel quel.

**Îlots (0.6.4)** : dépose le modèle dans `personnages/<id>/modeles/` puis glisse-le dans le
champ **Scene Ilot** (groupe « Îlot ») de `classe.tres`. Racine Node3D, dessus de l'îlot à
Y=0, avec un `Marker3D` nommé **Emplacement** là où le personnage se tient (sinon il est posé
à l'origine). Règle Taille Ilot, Position Ilot et Rotation Ilot. Si la scène contient un
AnimationPlayer, sa première animation est jouée en boucle (eau, particules…). Sans scène,
l'îlot générique (`ui/rang/scene/ilot_generique.gd`) le remplace. Le rideau et le plancher
sont l'image `ui/rang/scene/rideau.webp` ; le projecteur, la lueur et l'ombre de l'îlot sont
dessinés par `ui/rang/scene/scene_personnage.gd`.

Le personnage fournit les clips compatibles avec son squelette. Renseigne marche, idle_combat, reaction (hit), mort, victoire, vitesse et sons sur la classe. Les sorts choisissent attack_horizontal, cast_pull, cast_buff, run, cast_one_hand, cast_two_hands ou cast_throw. Si le geste manque, le lecteur essaie lancer_defaut puis une impulsion visuelle. Pour une bibliothèque nommée, indique le nom complet bibliothèque/clip. Les effets et sons restent facultatifs.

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

Sous Ubuntu, la batterie complète (règles, logique serveur, ENet réel avec coupures et relance de client) :

```bash
GODOT=~/apps/godot/Godot_v4.7.2-stable_linux.x86_64 ./tests/lancer_tests.sh
```

`COMPLET=1` lance le salon à 10 clients, `PORT=7791` change le port de test. Les données `user://` des tests sont isolées dans `/tmp` : tes sessions de jeu ne sont pas touchées.

**Limites** : modèles provisoires, icônes génériques, animations et sons définitifs à intégrer, IA d'entraînement encore simple, aucune persistance de comptes sur le serveur. Les profils sont enregistrés localement dans `user://personnages.json`. Les parties vivent en mémoire serveur : un redémarrage du serveur les efface.

## Interface 0.3

Utilise cette version sur le serveur et chaque client. Les messages réseau incluent les statistiques du combat et les retraits de PA et PM.

- La roue dentée ouvre les paramètres. Les volumes se préécoutent directement. Appliquer enregistre le tout dans `user://options.cfg`. Réinitialiser modifie le formulaire avant application. Le jeu est en français.
- Dans Commandes, clique une touche puis presse la nouvelle. Deux raccourcis identiques s’échangent. Par défaut, G ouvre le grimoire hors combat et hors salon. C ouvre la fiche détaillée depuis les menus hors salon et en combat. Échap ferme la fiche.
- Choisis quatre sorts communs en plus des six sorts de classe. Enregistre le profil avant de créer ou rejoindre un salon.
- En combat, survole un personnage pour lire sa fiche rapide, un portrait dans la frise pour ses effets et une icône pour le détail du sort. Le bilan compte les pertes effectives de PV, les soins effectifs et les points de bouclier accordés. Chacun consulte ses résultats aussi longtemps qu’il veut et revient au salon quand il le décide.
- Le guide GUIDE_AUDIO.md détaille les emplacements et les boucles. Les pistes et modèles définitifs restent à fournir.
- La scène tests/captures.tscn génère des captures de démonstration avec des participants et des résultats simulés. Les PNG vont dans `user://` ou le dossier existant défini par RANG_CAPTURES.

## Multijoueur 0.4

Le serveur et tous les clients doivent être en 0.4 (protocole 4, `arena/protocole.gd`). Un client d’une autre version est refusé avec « Version incompatible. Veuillez mettre votre jeu à jour. »

- **Pas d’abandon** : dès le placement, personne ne peut quitter le combat avant sa fin (le serveur refuse aussi). On quitte librement le salon avant le combat et après les résultats.
- **Déconnexion** : un joueur déconnecté n’est jamais retiré du salon ni du combat. Il reste sur sa case, peut être frappé, soigné, empoisonné ou déplacé, et meurt selon les règles normales. Quand son tour arrive, le serveur le passe après une grâce de 10 s avec tous les effets de début et de fin de tour. S’il ne revient pas, son équipe joue sans lui.
- **Placement** : une déconnexion ne lance pas le combat ; il démarre à la fin du délai normal, l’absent garde sa case.
- **Salon** : un absent garde sa place, son équipe et son personnage. Le combat ne peut pas être lancé tant qu’un joueur est déconnecté ou consulte encore ses résultats. Si l’hôte se déconnecte, le droit de lancer passe au premier joueur connecté.
- **Reconnexion** : le client réessaie seul toutes les 3 s (« Connexion perdue · Tentative de reconnexion… ») et retrouve son identité, son personnage, son équipe et l’état exact du combat (PV, PA, PM, effets, relances, tour, temps restant). Un joueur mort pendant son absence revient en spectateur. Hors combat, le bouton « Menu principal » du bandeau arrête les essais sans perdre la place.
- **Fermer et rouvrir le jeu** : la session est gardée dans `user://sessions` et la partie reprend automatiquement au lancement.
- **Tout le monde déconnecté** : le combat est gelé. Si personne ne revient en 10 min, il est clos sans vainqueur et le salon libéré.
- **Entraînement** : choix de l’adversaire (classes du catalogue ou Aléatoire). L’IA utilise attaques, soins, boucliers et renforts selon les effets des sorts.

Les délais se règlent dans `donnees/config_serveur.tres` (grâce du tour d’un absent, délai quand tous sont absents, expiration des sessions, détection des coupures ENet). La logique serveur est dans `arena/serveur/` : `RegistreSessions` (identités) sera remplacé par l’authentification des comptes sans toucher aux salons ni aux combats.
