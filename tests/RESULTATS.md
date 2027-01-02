# Vérifications du prototype

## Classe Mili (sur 89664a8) — Ubuntu, Godot 4.7.2 stable officiel, GL Compatibility, API à 10 classes

| Bloc | Contenu | Résultat |
|---|---|---|
| `godot --headless --editor --path . --import` | ressources de Mili | aucune erreur |
| `regles.gd` — Mili | fiche, 10 classes, icônes, images, modèle, os, clips, masque, îlot, sons vides ; portées exactes et une case au-delà, bonus de portée sur Bourrasque et Tempête seulement ; ligne de vue ; refus sans coût ; échange puis dégâts, même mortels ; attraction en ligne, en diagonale (moitié arrondie au supérieur), bloquée par une case voisine, axe le plus long ; poussée contre un mur ; élan refusé en diagonale, occupé ou coupé ; trois couloirs tournés dans les quatre sens, coupés au bord et par un mur, un seul coup par ennemi, aperçu identique ; deux Peaux de grès : 16 → 8 PA et +10, troisième refusée, expirations décalées, plus ancienne remplacée ; reconnexion ; deux clients identiques ; IA : aligne deux ennemis avant la Tempête, pas de Mirage dans un groupe ; entraînement complet contre les dix classes | OK |
| `regles.gd` — ensemble | 29 échecs **déjà présents sur 89664a8** sans ce travail (équilibrage de Zoeth, Kinnik, Syro…) ; mêmes lignes avant et après | inchangé |
| `lancer_tests.sh` | logique serveur, comptes, écrans, duel, IA, salon à 4 clients, fermeture et reprise, coupure réseau de 20 s, ancienne version | OK (seul `regles.gd`, voir ci-dessus) |
| `e2e_comptes.sh` (API réelle) | catalogue de l'API conforme, Mili (joueur5) contre le bot Mili, résultat enregistré | OK (bloc Mili rejoué à part après l'avoir placé à la suite du redémarrage du serveur) |
| Backend `ruff` + `pytest` (base `_test` isolée) | Mili ajoutée aux tests de personnage et de résultats | 43 passed |
| Animations | mains, bras et éventail contre les vêtements, image par image sur les 26 clips (modèle détaillé) | 3 images avec un effleurement de quelques millimètres |

Captures sous Xvfb : création (10 classes, îlot, recoloration), accueil, grimoire, six sorts joués
avec les vraies règles. `integration_fx.tscn` s'arrête sur une assertion (ligne 62) déjà présente avant Mili.

## Vidéo d'ouverture (sur d8e2262) — Ubuntu, Godot 4.7.2 stable officiel, GL Compatibility

| Bloc | Contenu | Résultat |
|---|---|---|
| Conversion | MP4 H.264 1080p 30 i/s 110 s (237 Mo) → Ogg Theora + Vorbis 1080p 30 i/s 110 s, 12 Mb/s, 154 Mo | — |
| `regles.gd` — nouveau bloc | rien de masqué par défaut ; fichier présent et lu comme `VideoStreamTheora` ; « Ne plus afficher » ne masque que cette vidéo (v9 et autres animations non) ; pas de doublon ; réactivation sans toucher aux autres | OK |
| `regles.gd` — ensemble | 41 échecs **déjà présents sur d8e2262** sans ce patch (25 d'équilibrage ; les autres sur Syro, dont les modèles LFS sont remplacés ici par un modèle de substitution) ; aucun nouvel échec | inchangé |
| Vidéo (Xvfb, clavier et souris X réels), 1920 × 1080 et 1280 × 720 | lecture ; Échap : fenêtre + pause ; Échap : reprise ; Reprendre ; case cochée au clic ; Passer ; retenu et écrit dans `user://options.cfg` ; une v9 s'affiche quand même ; Paramètres › Général : interrupteur éteint, rallumé + Appliquer = réactivée | OK |
| Connexion réelle (API, joueur1) | connexion → cinématique du Lieur → vidéo (l'Accueil attend) → Échap → Passer → Accueil ; rien masqué sans la case | OK |
| `lancer_tests.sh` | tous les autres blocs (clients sans écran : vidéo jamais jouée) | OK (seul `regles.gd`, voir ci-dessus) |
| `e2e_comptes.sh` (API réelle) | inchangé | BOUT EN BOUT : OK |

## HUD compact, fiche fixe, vol de vie (sur b08c8fd) — Ubuntu, Godot 4.7.2 stable officiel, GL Compatibility

| Bloc | Contenu | Résultat |
|---|---|---|
| `regles.gd` — nouveau bloc | vol de vie 50 % de Ponction dans l'infobulle (+120 à 160) ; pas de ligne sans vol ; aperçu : rien à PV max, plafonné aux PV manquants, = 50 % de la perte prévue, bouclier déduit ; au lancer, coup de soin sur le lanceur juste après le coup de dégâts (valeur = PV gagnés) ; aperçu du soin de Conservation sur l'allié, plafonné ; préférence `barre_position` | OK |
| `regles.gd` — ensemble | 25 échecs **déjà présents sur b08c8fd** avant ce patch (anciennes valeurs d'équilibrage : caractéristiques, portées de Kinnik, rayons des glyphes 4 / 2, Dans le viseur, Grâce) ; aucun nouvel échec | 25 erreurs (inchangé) |
| Partie réelle (serveur local + bot, Xvfb, pointeur X réel), 1920 × 1080 et 1280 × 720 | barre de 86 px en bas à droite, aucune case libre dessous ; glissée par la poignée et retenue ; collée au bord gauche ; bornée en haut avec les fioles visibles ; infobulle de sort sous la barre placée en haut ; fiche fixe en haut à droite (1394, 84) puis à gauche quand la barre y est ; remise en place | OK |
| Captures | barre par défaut, barre déplacée, infobulle Ponction avec la ligne de vol de vie, fiche à droite / à gauche, aperçu du vol au-dessus du Siphon, aperçu du soin de Syro sur un allié | — |
| `lancer_tests.sh` | tous les autres blocs | OK (seul `regles.gd`, voir ci-dessus) |
| `e2e_comptes.sh` (API réelle) | inchangé | BOUT EN BOUT : OK |

## Grand Théâtre redessiné (sur f74f789) — Ubuntu, Godot 4.7.2 stable officiel, GL Compatibility

| Bloc | Contenu | Résultat |
|---|---|---|
| `godot --headless --editor --path . --import` | fond, motifs, shaders | aucune erreur |
| `regles.gd` — théâtre | 21 × 21, 29 obstacles, 412 libres ; branche seulement pour cette carte ; 17 soleils, 10 masques, 2 Fanaux ; UV des pointes ; module d'une case ; 29 modules + 1 ombre ; fond 882 + 88 triangles ; pas de parallaxe | REGLES : OK |
| Partie réelle (serveur local + bot, Xvfb, pointeur X réel), 1920 × 1080 et 1280 × 720 | cadrage = illustration (pointes à ±1 px) ; sélection des 441 cases par coordonnées du monde à 100 %, 150 %, 200 %, dans les quatre coins après glisser et au retour à 100 % : 0 erreur ; survol et chemin ; clic de déplacement confirmé par le serveur ; portée et zone ; annulation au clic droit (parquet visible de nouveau) ; lancer au clic ; zoom à la molette, glisser au bouton central borné au cadre | OK |
| Captures | vue à 100 % (10 personnages), détail à 200 %, personnage derrière un relief visible, coins, comparaison avec `Rang_Grand_Theatre_29.png` (couleurs des reliefs à ±5 près) | — |
| `lancer_tests.sh` | toute la batterie | TOUS LES TESTS : OK |
| `e2e_comptes.sh` (API réelle) | inchangé | BOUT EN BOUT : OK |

Seule arène du jeu : aucune seconde carte à vérifier. La proportion en haut du losange diffère
de l'illustration (projection orthographique : pointes gauche/droite à 489 px au lieu de
459 px) ; le parquet est redressé sur la vraie grille, donc les cases restent justes.

## Classe Syro (sur 85c3433) — Ubuntu, Godot 4.7.2 stable officiel, API à 9 classes

| Bloc | Contenu | Résultat |
|---|---|---|
| `godot --headless --editor --path . --import` | ressources de Syro | aucune erreur |
| `regles.gd` — Syro | fiche, 9 classes ; images fournies liées aux bons champs (192 × 192, 244 × 340, illustration avec alpha) ; six icônes 160 × 160 fournies ; modèle : clips, pelle, points FX, hauteur, zones de couleur, glace non teintée ; créatures hors catalogue ; Faux 288–320, soin 144–160 ; case invalide refusée sans dépense ; 3 invocations pour 15 PA, ordre Syro → créatures → ennemi ; relance ; IA des trois créatures sans blocage, dégâts crédités à Syro, carapace une fois ; croix sans diagonales, 4 lancers à 16 PA ; 4e soin refusé, soin sur invocation plafonné ; bénéfice sur soi seul, 16 → 15 puis 18, 18, 16, bouclier expiré, reconnexion sans PA doublés ; mort de Syro ; 5v5 avec 2 Syro, plus de 10 entités, instantané, résultat à 10 participants ; IA de Syro : bénéfice puis invocations | REGLES : OK |
| Mesure IA | créatures vivantes en partie longue : 3, 3, 3, 4, 6, 6, 7, 7, 8… (plafond 8 sur la carte de test) | — |
| `lancer_tests.sh` | toute la batterie | TOUS LES TESTS : OK |
| `e2e_comptes.sh` (API réelle) | + Syro (joueur7) contre le bot Syro, résultat enregistré | BOUT EN BOUT : OK |
| Backend `ruff` + `pytest` | syro ajoutée aux tests de personnage et de résultats | 41 passed |

Captures sous Xvfb : création (9 classes), grimoire et barre (icônes fournies sans bordure
ajoutée), combat avec les trois créatures dans la timeline, effets.

## Invocations (sur 335734b) — Ubuntu, Godot 4.7.2 stable officiel, API 8 classes

| Bloc | Contenu | Résultat |
|---|---|---|
| `regles.gd` — invocations | case occupée refusée ; deux créatures sans limite ; ordre invocateur → créatures → suivant ; IA, équipe, prête ; dégâts fixes 300 malgré 1 500 d'intensité, 100 % de critique, renfort, puissance et résistance ; bonus fixe +100 ; deux morsures de 300 jouées par l'IA, créditées à l'invocateur ; mort de l'invocateur ; victoire sans compter les créatures ; durée 2 tours et permanente ; piège déclenché par une créature ; serveur : identifiant dynamique, instantané, ordre, reconnexion, tour joué par l'IA, résultat officiel sans créature, bonus transmis | REGLES : OK |
| Client réel (Xvfb) | créature reçue, vue ajoutée, invocateur et ordre corrects ; retirée à la mort de l'invocateur | OK |
| `lancer_tests.sh` | toute la batterie | TOUS LES TESTS : OK |
| `e2e_comptes.sh` (API réelle) | inchangé | BOUT EN BOUT : OK |

Modèles de Zoeth, Silex, Kinnik et Farba (Git LFS) non téléchargeables ici : remplacés
localement pour les tests, jamais livrés.


## Classes Silex et Kinnik (sur 0.8.6 + Zoeth) — Ubuntu, Godot 4.7.2 stable officiel, API à 8 classes

| Bloc | Contenu | Résultat |
|---|---|---|
| `godot --headless --editor --path . --import` | nouvelles ressources | aucune erreur |
| `regles.gd` — Silex | 9 000 PV (les autres ≥ 10 000) ; dégâts 320–368 / 416–464 ; Écrin (portée 0, ennemi refusé) ; Verrière (losange de rayon 2, rien aux ennemis ni hors zone) ; Contre-jour derrière un mur, pas sur soi ; Cristallisation 600 → 1 200 → 800 → 900 après un bouclier posé ensuite, refus sans bouclier ni cumul, allié mort, reconnexion ; mixte de 10 ; IA | OK |
| `regles.gd` — Kinnik | dégâts 304–352 / 400 / 448, soin 352 ; pose sans pulse, coin et mur ; glyphes superposés ; Chef-d'œuvre (refus sans glyphe, allié épargné, rien consommé, autre Kinnik non activé) ; pulses en début de tour, traversée sans effet ; PM non cumulés ; expiration au 2e tour du peintre après son soin ; mort du peintre ; piège : case occupée et doublon refusés, superposition entre équipes, traversé à mi-chemin, mortel (trajet arrêté), poussée, téléportation, 3 tours ; paquets : piège absent chez le rival et dans la diffusion commune, lancer masqué ; resynchronisation sans pulse ; mixte de 10 ; IA | OK |
| Mesure IA | boucliers de Silex : ~600 par tour en 1v1, ~1 240 en 5v5 | — |
| `reseau_logique` | entraînement contre les 8 classes | 197 vérifications, 0 échec |
| `lancer_tests.sh` | toute la batterie | TOUS LES TESTS : OK |
| `e2e_comptes.sh` (API réelle) | Kinnik (joueur1) contre Silex (joueur2) avec kill -9 et reprise ; Zoeth contre le bot Zoeth ; Kinnik contre le bot Silex ; historique | BOUT EN BOUT : OK |
| Backend `pytest` | 39 tests (création, lecture, mise à jour, refus, persistance et résultats pour zoeth, silex, kinnik) | 39 passed |

Captures sous Xvfb : création de Silex et de Kinnik (images provisoires), combat avec les trois
glyphes et le piège.


## Classe Zoeth (sur 0.8.6) — Ubuntu, Godot 4.7.2 stable officiel, API avec Zoeth sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `godot --headless --editor --path . --import` | nouvelles ressources | aucune erreur |
| `regles.gd` (bloc Zoeth) | fiche, ordre des sorts, icônes, infobulles ; dégâts 480–544 / 384–432 / 656–752 ; 16 PA 6 PM → Flemme 22/0 → élan 19 → téléportation 17 ; 2 PM retirés → 20 ; Flemme refusée sans PM ; élan bloqué par un mur ; téléportation refusée sur un mur ; Dernière prise refusée avant Flemme sans dépense, acceptée après ; marqueur conservé par l'instantané et expiré au tour suivant ; combat mixte de 10 avec deux Zoeth (40 changements de tour) ; IA à portée et IA loin | REGLES : OK |
| `reseau_logique` | entraînement contre chaque classe dont Zoeth, IA Zoeth au serveur | 183 vérifications, 0 échec |
| `lancer_tests.sh` | toute la batterie | TOUS LES TESTS : OK |
| `e2e_comptes.sh` (API réelle) | catalogue de l'API vérifié avec 6 classes ; Zoeth créé par l'API (joueur1) contre une classe d'origine (joueur2), sorts et couleur appliqués, kill -9 puis reprise, résultats dans l'historique ; Zoeth contre le bot Zoeth (joueur5) | BOUT EN BOUT : OK |
| `reprise_ui.sh` | reprise combat / placement / salon | 7 PASS |
| Backend `pytest` | 35 tests dont création, lecture, mise à jour, refus d'IDs étrangers, persistance après reconnexion, résultat contre un bot Zoeth, statistiques par classe | 35 passed |

Captures sous Xvfb : création (Zoeth sélectionné, illustration 2D), grimoire et infobulles,
adversaire d'entraînement (7 cartes), combat avec deux Zoeth, aperçu des cases de l'élan.


## Écran de connexion animé (sur 0.8.6) — Ubuntu, Godot 4.7.2 stable officiel, API 0.6.6 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `connexion_test.tscn` (nouveau, dans `lancer_tests.sh`) | ni théâtre, ni en-tête, ni barre d'état ; boucle d'attente ; icônes ≥ 48 px et infobulles ; pause = aucun lecteur vidéo, choix enregistré dans `options.cfg` ; son ; œil ; « Rester connecté » ; Entrée email → mot de passe ; mot de passe oublié sans email ; « Créer un compte » ; F10 ; cinématique simulée (fondu, film, boucle libérée, Échap sans menu, un seul accueil, lecteurs libérés) ; animations coupées ; média absent ; compte changé pendant le film | 32 PASS, CONNEXION : OK |
| `interactions_test` avec API (`e2e_comptes.sh`) | champs vides, email mal formé, mauvais mot de passe sans cinématique ; succès : indicateur sur le bouton sans écran de chargement, double clic sans second envoi, cinématique puis accueil, lecteurs libérés | OK |
| `reprise_ui.sh` | état « connexion » lu sur le bouton (plus de barre d'état sur cet écran) ; reprise combat / placement / salon | 7 PASS |
| `lancer_tests.sh` | + bloc « Écran de connexion animé » | TOUS LES TESTS : OK |
| `e2e_comptes.sh` | inchangé hors connexion | TOUS LES TESTS : OK |
| Mot de passe oublié | `Api.mot_de_passe_oublie` contre l'API réelle | 202 |
| `lancer_client.ps1` | les vidéos `.ogv` ne sont plus exigées avec un `.import` (Godot les lit sans import, `.uid` seul) | corrigé après essai sous Windows |

Captures sous Xvfb : écran en 1920×1080 (comparé à `A_VALIDEE.png`), 1280×720 et 1024×576,
erreurs sous les champs, fondu du formulaire, film du jugement, lueur finale, fondu vers
l'accueil.


## 0.8.6 — infobulles des sorts à la création

| Bloc | Contenu | Résultat |
|---|---|---|
| `ui_arena.tscn` | + 6 lignes de sorts survolables, infobulle visible sur le bon sort, fond de survol, disparition à la sortie | PASS INFOBULLE SORTS CREATION, UI ARENA : OK |
| `lancer_tests.sh` | inchangé | TOUS LES TESTS : OK |

Capture vérifiée sous Xvfb : infobulle de Sang brûlant ouverte à gauche du curseur.


## 0.8.5 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel

| Bloc | Contenu | Résultat |
|---|---|---|
| `ui_arena.tscn` (désormais dans `lancer_tests.sh`) | couleurs (icônes Aléatoire / Réinitialiser, Enregistrer), menu amis (groupes repliables, survol), médaillon VS, bilan de 1v1 à 5v5 ; + places libres : 6 places inertes sans menu Amis, puis survol (bordure blanche de 2 px, texte blanc), clic = menu Amis ouvert en restant au salon, reclic = reste ouvert | PASS PLACES LIBRES, UI ARENA : OK |
| `lancer_tests.sh` | + bloc « Démo des écrans » | TOUS LES TESTS : OK |

Capture vérifiée sous Xvfb : place libre survolée (bordure blanche, « + » et texte blancs,
infobulle « Inviter un ami »).


## 0.8.4 — nouveau logo

Import sans erreur, `lancer_tests.sh` : TOUS LES TESTS : OK. Capture de l'accueil vérifiée
sous Xvfb : logo net dans l'en-tête, onglets non recouverts.


## 0.8.3 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.6 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `captures_combat.tscn` | + infobulles de la fiche (Intensité sous la tuile, Concentration au-dessus et alignée à droite, disparition à la sortie) ; zoom : 3 crans de molette = ×1,52, le point sous la souris ne bouge pas, glisser au bouton central borné au plateau, dézoom complet = vue de départ | PASS INFOBULLES FICHE, PASS ZOOM |
| `interactions_test.tscn` sans compte | + infobulle de la tuile PM avec le malus ; blanc choisi enregistré en `#FEFEFE`, noir en `#000000`, retour sans modification | INTERACTIONS : OK |
| `personnages_test` (dans `lancer_tests.sh`) | Réinitialiser rend exactement la couleur de départ (même `#FFFFFF`) | OK |
| `lancer_tests.sh`, `e2e_comptes.sh`, `reprise_ui.sh`, `options_test.tscn`, `integration_fx.tscn` | inchangés | TOUS OK |

Mesures (API locale, joueur1 avec 15 parties) : ouverture de l'Historique en 0,1 s pour les
données et 12 ms de construction (avant : environ 7 s et 5 s) ; page suivante en 60 ms.
Catalogue des classes au démarrage sans chargement de modèle ; 50 appels à
`CatalogueArena.classe()` en 1 ms.


## 0.8.2 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.6 sur PostgreSQL 16

Rangement après les modèles 3D (0.8.0 : Lieur, Siphon, Farba ; 0.8.1 : Flambeur), vérifié
depuis un clone neuf de `b03533f` puis avec les changements 0.8.2.

| Bloc | Contenu | Résultat |
|---|---|---|
| Import du projet | GLB, textures, effets `.res` | 0 erreur de script |
| `integration_fx.tscn` | palettes, 40 lancers sur 30 sorts, 201 images du Flambeur, enchaînement, marche, mort | INTEGRATION FX OK |
| `interactions_test.tscn` sans compte | accueil (nouveautés 0.8.2), fenêtre « Voir tout », fiche, paramètres | INTERACTIONS : OK |
| `options_test.tscn` | inchangé | OK |
| `lancer_tests.sh` | inchangé | TOUS LES TESTS : OK |
| `e2e_comptes.sh` | contrôle du catalogue : attente jusqu'à 30 s (le serveur démarre plus lentement avec les modèles) | BOUT EN BOUT : OK |

Captures vérifiées sous Xvfb : accueil et création du Flambeur et du Lieur, effets des sorts
en combat (Flambade, Sang brûlant, Fournaise, Chaos, Jugement, Carapace), nouveautés.


## 0.6.7.1 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.6 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `comptes_logique.tscn` | + `amis_api_indisponible` : pas de liste pendant la panne, nouvel essai à 5 s (ami en ligne, ami prévenu), 1 lecture + 3 essais puis abandon | 80/80 OK |
| `e2e_comptes.sh` | + joueur10 se déconnecte puis se reconnecte au compte dans le salon de joueur9 : il revoit joueur9 « en salon » | BOUT EN BOUT : OK |
| `lancer_tests.sh` | inchangé | TOUS LES TESTS : OK |

Avant le correctif, le même scénario (reproduit avec deux clients et un vrai serveur) laissait
la liste de présence vide après la reconnexion.


## 0.6.7 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.6 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `interactions_test.tscn` sans compte | blocs 0.6.6 + accueil 0.6.7 (barre du personnage, nouveautés, rien du compte en local, « Voir tout » ouvre la liste) ; fiche : 12 tuiles, aucun bonus hors combat, malus de PM en pastille rouge avec infobulle et total corrigé | 90/90 OK |
| `interactions_test.tscn` avec l'API | blocs 0.6.6 + carte « Ton compte » chargée, amis en ligne et dernière partie, clic sur la dernière partie → historique | 15/15 OK |
| `captures_combat.tscn` | carte des effets fermée par défaut, ouverte au clic sur un portrait, refermée par un second clic ou ✕, cachée pendant la fiche de survol ; Paramètres du combat dans la fenêtre commune : onglet Combat par défaut, curseur d'opacité du chat → brouillon, pastille de modification, Appliquer actif ; 4 onglets et fiche capturés | OK |
| `lancer_tests.sh` | inchangé | TOUS LES TESTS : OK |
| `e2e_comptes.sh` | inchangé | BOUT EN BOUT : OK |
| `reprise_ui.sh` | inchangé | OK |
| `options_test.tscn` | Paramètres au menu par la fenêtre commune | OK |

Captures vérifiées sous Xvfb : accueil (compte joueur1 avec 15 parties, et mode local),
fenêtre des nouveautés, fiche de caractéristiques au menu et en combat, paramètres du combat
(4 onglets).


## 0.6.6 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.6 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `interactions_test.tscn` sans compte | blocs 0.6.5.1 + Mes personnages (carte choisie plus grande, barre Couleurs / Sorts / JOUER, infobulle, pas de corbeille en local, sélection au clic) ; grimoire (6 sorts de classe, une carte par sort commun, case vidée → Enregistrer grisé avec « Choisis encore 1 sort », pastille de modification, case « + » visée puis remplie, infobulle de style plat) ; Salons (sans entraînement, Coller, boutons à coins coupés, globe → Paramètres › Général) ; salle d'attente (LANCER grisé avec la raison, format 2 v 1, joueur déconnecté grisé, discussion) ; pastilles grises hors ligne ; noms de touches ; date relative ; milliers ; Paramètres en fenêtre (par-dessus l'accueil, dernier onglet, Appliquer grisé puis actif, 5 curseurs, brouillon gardé entre onglets, touche qui écoute, Échap ferme sans rien garder, test réseau, Annuler) | 85/85 OK |
| `interactions_test.tscn` avec l'API (joueur8) | blocs 0.6.5 + pastille verte du compte, corbeille dans la barre, historique avec statistiques par classe et une ligne par partie | 12/12 OK |
| `lancer_tests.sh` | inchangé + interactions | TOUS LES TESTS : OK |
| `e2e_comptes.sh` | inchangé + historique de joueur8 | 18/18, BOUT EN BOUT : OK |
| `reprise_ui.sh` | inchangé ; contrôle des icônes de classe passé de 512 à 160 px | OK |
| `options_test.tscn` | Paramètres en fenêtre : fermée avant le raccourci G | OK |
| Backend `pytest` | 32 tests + `test_class_statistics` | 33/33 OK |

Tests adaptés : la barre d'état est maintenant en trois parties (compte, serveur, message) ;
`texte_statut()` rend le texte complet que `reprise_ui`, `e2e_amis_test` et
`interactions_test` vérifiaient sur l'ancien libellé unique.

Captures vérifiées sous Xvfb : Mes personnages (local et compte), grimoire avec l'infobulle du
combat, Salons sans titre, salle d'attente face à face, Paramètres (4 onglets), historique
d'un compte (15 parties, 3 pages), barre de sorts en combat avec les nouvelles icônes.


## 0.6.5.2 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel

Images et position du logo seulement. `lancer_tests.sh` : TOUS LES TESTS OK
(dont `interactions_test` 45/45 et `personnages_test`). Captures vérifiées sous Xvfb :
en-tête (logo, onglets, Paramètres, Quitter), accueil (icônes du panneau Jouer).


## 0.6.5.1 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.3 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `interactions_test.tscn` sans compte | blocs 0.6.5 + fenêtre moderne (panneau arrondi, bordure fine) ; adversaire : une carte par classe + aléatoire ; « Choisir un personnage » : une ligne par personnage, Échap ferme sans rejoindre ; invitation d'ami moderne ; bouton Quitter rouge discret | 45/45 OK |
| `interactions_test.tscn` avec l'API (joueur8) | inchangé | 8/8 OK |
| `lancer_tests.sh` | inchangé | TOUS LES TESTS : OK |
| `e2e_comptes.sh` | inchangé (dont invitation reçue et salon rejoint) | 18/18, BOUT EN BOUT : OK |
| `reprise_ui.sh` | inchangé | OK |

Captures vérifiées sous Xvfb : adversaire d'entraînement, « Quitter sans enregistrer ? »,
choix du personnage pour rejoindre un ami, invitation d'ami, confirmation avant de quitter.


## 0.6.5 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.3 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `interactions_test.tscn` sans compte | chargement court invisible, écran après le délai, texte modifiable, fermeture ; bouton en chargement grisé puis rendu ; notifications limitées ; accueil option A (boutons, pas d'historique en local) et en-tête ; nom vide → erreur sous le champ, effacée à la saisie ; création modifiée → « Quitter sans enregistrer ? », Échap ferme la fenêtre sans changer de page, Rester garde, Quitter abandonne ; création réussie sans question ; couleurs et sorts communs non enregistrés ; fenêtre d'adversaire fermée par Échap ; confirmation avant de quitter le jeu | 39/39 OK |
| `interactions_test.tscn` avec l'API (joueur8) | champs vides, email mal formé et mauvais mot de passe : erreurs sous les champs, chargement fermé et bouton rendu ; connexion : écran de chargement puis accueil avec Historique et Amis | 8/8 OK |
| `personnages_test.tscn` (local et API) | inchangé | 12/12 et 7/7 OK |
| `lancer_tests.sh` | blocs 0.6.4 + interactions | TOUS LES TESTS : OK |
| `e2e_comptes.sh` | blocs 0.6.4 + connexion de joueur8 | 18/18, BOUT EN BOUT : OK |
| `reprise_ui.sh` | états de l'interface + reprise en combat, placement et salon | OK |
| `options_test.tscn` | inchangé | OK |

`reprise_ui.sh` : le contrôle des états attendait « Serveur de jeu · Hors partie » une fois le
compte connecté. Depuis la 0.6.3, la connexion au compte ouvre aussi la connexion permanente
au serveur de jeu : le contrôle échouait déjà sur la 0.6.4 non modifiée. Il vérifie maintenant
que l'état du serveur de jeu est affiché, quel qu'il soit.

Captures vérifiées sous Xvfb : accueil (local et compte), écran de chargement,
« Quitter sans enregistrer ? », erreur sous le nom, erreur de mot de passe, notification,
confirmation avant de quitter.

Non testés ici : Windows, Docker, salon à 10 clients (échec connu de l'environnement à 2 cœurs).


## 0.6.4 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.3 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `personnages_test.tscn` sans compte | aucun personnage → création ; création de deux personnages locaux ; choix de classe ; dé ; doublon nom + classe refusé ; sélection sans changement de classe ; mode couleurs ; Réinitialiser ; couleurs relues dans `personnages.json` | 12/12 OK |
| `personnages_test.tscn` avec l'API (joueur7) | création Flambeur puis Siphon via l'API, sélection, couleurs enregistrées dans l'API, suppression des personnages de test | 7/7 OK |
| `lancer_tests.sh` | règles, logique serveur, comptes simulés, écrans Personnages, duel, IA, salon 4 clients, kill -9 + reprise, gel + reconnexion, ancienne version | OK |
| `e2e_comptes.sh` | blocs 0.6 et 0.6.3 + écrans Personnages et Création de joueur7 | 17/17 OK |

Test « processus gelé » : le gel passe de 12 à 20 s. ENet ne vérifie le délai maximal (8 s)
qu'à chaque renvoi d'un paquet, et l'intervalle entre renvois double ; selon le RTT mesuré,
un gel de 12 s pouvait se terminer avant la vérification suivante. La 0.6.3 passait par
hasard de timing ; avec 20 s la coupure est toujours détectée.

Captures vérifiées sous Xvfb : Mes personnages (compte et local), création (vide, Farba,
Siphon), modification des couleurs.

Non testés ici : Windows, Docker, salon à 10 clients (échec connu de l'environnement à 2 cœurs).


## 0.6.3 — Ubuntu (conteneur Linux, 2 cœurs), Godot 4.7.2 stable officiel, API 0.6.3 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `comptes_logique.tscn` (API simulée) | 14 scénarios 0.6 + présence des amis (en ligne, en salon, en combat, hors ligne), invitation (refus hors salon, non-ami, ami absent ou déjà en salon ; expiration 60 s), mise à jour après ajout/retrait | 17/17 OK |
| `reseau_logique.tscn`, `regles.gd`, duel ENet, entraînement IA, kill -9 + reprise, gel 12 s, ancienne version | inchangés | OK |
| `salon_test` 10 clients | 11 processus Godot sur 2 cœurs : délais ENet dépassés en cascade (déconnexions/reconnexions), le test expire | ÉCHEC — identique sur la 0.6.2 non modifiée ; 4 clients OK ; 5v5 en mémoire OK |
| `e2e_comptes.sh` (API réelle) | blocs 0.6 + connexion permanente dès le menu, demande d’ami acceptée (cloche), présence « en ligne », invitation reçue et salon rejoint, présence « en salon », serveur de jeu arrêté puis relancé au menu : indicateur discret sans bandeau, reconnexion avec un nouveau ticket | BOUT EN BOUT : OK |

Captures vérifiées sous Xvfb : liste d’amis (en ligne, en salon, hors ligne, bouton Inviter),
ajout par `Nom#0042`, demandes reçues, fenêtre d’invitation avec compte à rebours.

Non testés ici : Windows, Docker.


## 0.6 — Ubuntu (conteneur Linux), Godot 4.7.2 stable officiel, API 0.6 sur PostgreSQL 16

| Bloc | Contenu | Résultat |
|---|---|---|
| `lancer_tests.sh` (mode `--sans-compte`) | import, règles, 17 scénarios 0.4, 14 scénarios comptes, duel ENet, IA, salon, kill -9 + reprise, gel 12 s, ancienne version | TOUS OK |
| `comptes_logique.tscn` (API simulée) | ticket et identité · refus sans ticket / jeton inconnu · API coupée · même compte sur deux clients · personnage officiel (anti-triche, autre compte, identifiant invalide) · relecture au lancement et personnage supprimé · reprise sans API · résultat officiel complet · API coupée puis rétablie (file durable) · annulation par dissolution · redémarrage du serveur (journal) · entraînement officiel · refus définitif · contrôle du catalogue | 14/14 OK |
| `e2e_comptes.sh` (API FastAPI + PostgreSQL réels, uvicorn local) | serveur sans clé refusé · catalogue vérifié · joueur1 contre joueur2 : connexion, personnalisation par l’API appliquée par le serveur, ticket, salon, combat · joueur2 tué (`kill -9`) puis relancé : reprise automatique du compte et de la partie · résultats officiels dans l’historique des deux comptes · entraînement de joueur3 | BOUT EN BOUT : OK |
| PostgreSQL après E2E | 3 matchs (2 privés, 1 entraînement) avec vainqueur, tours, durée et dégâts par personnage ; 6 tickets, tous consommés une fois | Vérifié en SQL |

Captures vérifiées sous Xvfb (rendu Compatibility) : connexion, accueil avec le compte, personnages du compte, éditeur de couleurs, historique et statistiques, paramètres (API, compte).

Non testés ici : Windows, Docker (le registre Docker Hub est inaccessible depuis cet environnement : ni l’image de l’API ni `Dockerfile.serveur` n’ont été construites ; `docker compose config` est valide), Internet.

## 0.4 — Ubuntu (conteneur Linux), Godot 4.7.2 stable officiel, headless

Commande : `COMPLET=1 GODOT=…/Godot_v4.7.2-stable_linux.x86_64 ./tests/lancer_tests.sh` — **TOUS LES TESTS : OK**.

| Bloc | Contenu | Résultat |
|---|---|---|
| Import | `--import` du projet complet | OK |
| `regles.gd` (existant) | 36 sorts, statistiques, carte, placement 5v5, commandes, dégâts, soins, buffs, poisons | OK |
| `reseau_logique.tscn` (163 vérifications) | combat 1v1 jusqu’à la victoire · combat 2v2 · déconnexion au placement · déconnexion en combat (tour passé après la grâce, pas de fin automatique) · reconnexion pendant son tour (temps non réinitialisé) · reconnexion après plusieurs tours · reconnexion d’un mort (scène spectateur) · poison de fin de tour et buff d’un absent · déconnexion de l’hôte · reconnexion au salon et connexion fantôme remplacée · refus d’abandon · résultats indépendants · nettoyage des sessions, salons et combats sans personne · classes adverses · IA par classe · versions incompatibles · emplacements de session locale | 17/17 OK |
| ENet réel (existant) | duel hôte/invité, entraînement IA, salon 10 clients | OK |
| ENet réel (nouveau) | client tué (`kill -9`) en combat puis relancé : reprise automatique, retour signalé | OK |
| ENet réel (nouveau) | client gelé 12 s (`SIGSTOP`) : bandeau, reconnexion automatique, même identité | OK |
| ENet réel (nouveau) | client à l’ancien protocole : message « Version incompatible… » puis déconnexion | OK |

IA d’entraînement observée (sorts utilisés en 400 pas de simulation, IA à 45 % de PV) :
Flambeur (aura de sang, bandage, attaques), Lieur (halo, bandage, rondache, attaques), Siphon, Lumpen et Farba (soins communs et l’ensemble de leurs attaques).

Captures vérifiées sous Xvfb (rendu Compatibility) : salon avec joueur déconnecté et joueur sur ses résultats, choix de l’adversaire, bandeau de reconnexion, frise d’initiative avec pastille « Hors ligne », absence du bouton d’abandon.

Non testés : Windows, Internet réel (latence, NAT), longues sessions de plusieurs heures.

## 0.3

Moteur de test : Godot 4.8 stable, Linux, rendu OpenGL Compatibility.

- Import du projet et démarrage du menu : OK.
- Scénario règles 36 sorts, placement symétrique, tenacité/retraits, aura, soins, dégâts, poison : OK.
- Deux processus clients ENet + serveur headless, salon, placement, déplacement et dégâts synchronisés : OK.
- Entraînement contre IA, tours, déplacements et dégâts : OK.
- Dix processus clients ENet + serveur headless, 5v5, salon, équipes, préparation et instantané de début de combat commun : OK sur les dix clients.
- Inspection du rendu réel du menu, du grimoire et de la scène de placement 1920×1080 : OK.
- Partie complète 5v5, équilibre compétitif, Windows 4.7.2, Internet, reconnexion longue, clips/sons personnalisés : non testés de bout en bout.
