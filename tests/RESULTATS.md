# Vérifications du prototype

Moteur de test : Godot 4.8 stable, Linux, rendu OpenGL Compatibility.

- Import du projet et démarrage du menu : OK.
- Scénario règles 36 sorts, placement symétrique, tenacité/retraits, aura, soins, dégâts, poison : OK.
- Deux processus clients ENet + serveur headless, salon, placement, déplacement et dégâts synchronisés : OK.
- Entraînement contre IA, tours, déplacements et dégâts : OK.
- Dix processus clients ENet + serveur headless, 5v5, salon, équipes, préparation et instantané de début de combat commun : OK sur les dix clients.
- Inspection du rendu réel du menu, du grimoire et de la scène de placement 1920×1080 : OK.
- Partie complète 5v5, équilibre compétitif, Windows 4.7.2, Internet, reconnexion longue, clips/sons personnalisés : non testés de bout en bout.
