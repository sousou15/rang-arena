#!/usr/bin/env bash
# Rang Arena — batterie de tests sous Ubuntu (sans API : mode --sans-compte).
# Les tests avec l'API réelle sont dans tests/e2e_comptes.sh.
#   GODOT=~/apps/godot/Godot_v4.7.2-stable_linux.x86_64 ./tests/lancer_tests.sh
# Options : PORT=7791 (port UDP de test), COMPLET=1 (salon 5v5 à 10 clients).
# Les données user:// (sessions, options) sont isolées dans un dossier
# temporaire via XDG_DATA_HOME : tes sessions de jeu ne sont pas touchées.

set -u
GODOT="${GODOT:-godot}"
PORT="${PORT:-7791}"
cd "$(dirname "$0")/.."
TMP="$(mktemp -d /tmp/rang_tests_XXXXXX)"
export XDG_DATA_HOME="$TMP/donnees"
mkdir -p "$XDG_DATA_HOME"
ECHECS=0
PIDS=()

nettoyer() {
	for p in "${PIDS[@]:-}"; do kill -9 "$p" 2>/dev/null; done
}
trap nettoyer EXIT

resultat() { # nom code
	if [ "$2" -eq 0 ]; then echo "  [OK]    $1"; else echo "  [ÉCHEC] $1 (voir $TMP)"; ECHECS=$((ECHECS + 1)); fi
}

serveur() { # fichier_log
	"$GODOT" --headless --path . -- --serveur --sans-compte "--port=$PORT" > "$1" 2>&1 &
	SERVEUR=$!
	PIDS+=("$SERVEUR")
	sleep 2
}

client() { # scène log arguments...
	local scene=$1 log=$2
	shift 2
	"$GODOT" --headless --path . "res://tests/$scene.tscn" -- --sans-compte "--port=$PORT" "$@" > "$log" 2>&1 &
	DERNIER=$!
	PIDS+=("$DERNIER")
}

attendre_fichier() { # chemin secondes
	local n=0
	while [ ! -f "$1" ] && [ $n -lt $(( $2 * 10 )) ]; do sleep 0.1; n=$((n + 1)); done
	[ -f "$1" ]
}

echo "Godot : $("$GODOT" --version 2>/dev/null)  ·  journaux : $TMP"
echo "== Import"
timeout 600 "$GODOT" --headless --path . --import > "$TMP/import.log" 2>&1
resultat "import du projet" $?

echo "== Règles (existant)"
timeout 300 "$GODOT" --headless --path . --script res://tests/regles.gd > "$TMP/regles.log" 2>&1
grep -q "REGLES : OK" "$TMP/regles.log"; resultat "regles.gd" $?

echo "== Logique serveur en mémoire (18 scénarios)"
timeout 900 "$GODOT" --headless --path . res://tests/reseau_logique.tscn > "$TMP/logique.log" 2>&1
code=$?
grep -E "^(PASS|FAIL) " "$TMP/logique.log" | sed 's/^/    /'
grep -q "LOGIQUE : OK" "$TMP/logique.log" && [ $code -eq 0 ]; resultat "reseau_logique" $?

echo "== Serveur avec comptes en mémoire (API simulée, 14 scénarios)"
timeout 900 "$GODOT" --headless --path . res://tests/comptes_logique.tscn > "$TMP/comptes.log" 2>&1
code=$?
grep -E "^(PASS|FAIL) " "$TMP/comptes.log" | sed 's/^/    /'
grep -q "COMPTES : OK" "$TMP/comptes.log" && [ $code -eq 0 ]; resultat "comptes_logique" $?

echo "== Écrans Personnages et Création (v0.6.4, profils locaux)"
XDG_DATA_HOME="$TMP/donnees_personnages" timeout 600 "$GODOT" --headless --path . res://tests/personnages_test.tscn -- --sans-compte > "$TMP/personnages.log" 2>&1
code=$?
grep -E "^(PASS|FAIL) " "$TMP/personnages.log" | sed 's/^/    /'
grep -q "PERSONNAGES : OK" "$TMP/personnages.log" && [ $code -eq 0 ]; resultat "personnages_test (local)" $?

echo "== Interactions du menu (v0.6.5) : Échap, confirmations, chargement, erreurs"
XDG_DATA_HOME="$TMP/donnees_interactions" timeout 600 "$GODOT" --headless --path . res://tests/interactions_test.tscn -- --sans-compte > "$TMP/interactions.log" 2>&1
code=$?
grep -E "^(PASS|FAIL) " "$TMP/interactions.log" | sed 's/^/    /'
grep -q "INTERACTIONS : OK" "$TMP/interactions.log" && [ $code -eq 0 ]; resultat "interactions_test" $?

echo "== Démo des écrans (bilan, couleurs, amis, salon, places libres)"
XDG_DATA_HOME="$TMP/donnees_ui_arena" timeout 300 "$GODOT" --headless --path . res://tests/ui_arena.tscn -- --sans-compte > "$TMP/ui_arena.log" 2>&1
code=$?
grep -q "UI ARENA : OK" "$TMP/ui_arena.log" && [ $code -eq 0 ]; resultat "ui_arena" $?

echo "== Écran de connexion animé =="
XDG_DATA_HOME="$TMP/donnees_connexion" timeout 120 "$GODOT" --headless --path . res://tests/connexion_test.tscn -- --sans-compte > "$TMP/connexion.log" 2>&1
code=$?
grep -q "CONNEXION : OK" "$TMP/connexion.log" && [ $code -eq 0 ]; resultat "connexion_test" $?

echo "== ENet : duel joueur contre joueur (existant)"
D="$TMP/duel"; mkdir -p "$D"
serveur "$D/serveur.log"
client client_test "$D/hote.log" --client=host "--code-file=$D/code"; H=$DERNIER
client client_test "$D/invite.log" --client=guest --agent=1 "--code-file=$D/code"; I=$DERNIER
wait $H; c1=$?; wait $I; c2=$?
grep -q "PASS DAMAGE" "$D/hote.log" && grep -q "PASS DAMAGE" "$D/invite.log" && [ $c1 -eq 0 ] && [ $c2 -eq 0 ]
resultat "client_test hôte + invité" $?
echo "== ENet : entraînement contre l'IA (existant)"
client client_test "$D/bot.log" --client=bot; wait $DERNIER
grep -q "PASS DAMAGE bot" "$D/bot.log"; resultat "client_test bot" $?
kill $SERVEUR 2>/dev/null; wait $SERVEUR 2>/dev/null

echo "== ENet : salon multi-clients (existant)"
S="$TMP/salon"; mkdir -p "$S"
TAILLE=4; [ "${COMPLET:-0}" = "1" ] && TAILLE=10
serveur "$S/serveur.log"
LISTE=()
for i in $(seq 0 $((TAILLE - 1))); do
	client salon_test "$S/client$i.log" "--agent=$i" "--taille=$TAILLE" "--code-file=$S/code"; LISTE+=("$DERNIER")
	sleep 0.3
done
OK=0
for p in "${LISTE[@]}"; do wait "$p" || OK=1; done
[ "$(grep -l "PASS réseau" "$S"/client*.log | wc -l)" -eq "$TAILLE" ] && [ $OK -eq 0 ]
resultat "salon_test $TAILLE clients" $?
kill $SERVEUR 2>/dev/null; wait $SERVEUR 2>/dev/null

echo "== ENet : fermeture du jeu en combat (kill -9) puis reprise au lancement"
R="$TMP/reprise"; mkdir -p "$R"
serveur "$R/serveur.log"
client reconnexion_test "$R/hote.log" --mode=hote "--dossier=$R"; HOTE=$DERNIER
sleep 1
client reconnexion_test "$R/invite.log" --mode=invite "--dossier=$R"; INVITE=$DERNIER
attendre_fichier "$R/combat_invite" 60; resultat "combat lancé" $?
kill -9 $INVITE 2>/dev/null; wait $INVITE 2>/dev/null
n=0; while ! grep -q "PASS ABSENT_VU" "$R/hote.log" && [ $n -lt 200 ]; do sleep 0.1; n=$((n + 1)); done
grep -q "PASS ABSENT_VU" "$R/hote.log"; resultat "déconnexion vue par l'hôte, joueur conservé" $?
sleep 4
client reconnexion_test "$R/reprise.log" --mode=reprise "--dossier=$R"; REPRISE=$DERNIER
wait $REPRISE
grep -q "PASS REPRISE" "$R/reprise.log"; resultat "reprise automatique après relance du client" $?
attendre_fichier "$R/retour_vu" 10; resultat "retour signalé à l'hôte" $?
kill -9 $HOTE 2>/dev/null; kill $SERVEUR 2>/dev/null; wait $SERVEUR 2>/dev/null

echo "== ENet : coupure réseau (processus gelé 20 s) et reconnexion automatique"
C="$TMP/coupure"; mkdir -p "$C"
serveur "$C/serveur.log"
client reconnexion_test "$C/hote.log" --mode=hote "--dossier=$C"; HOTE=$DERNIER
sleep 1
client reconnexion_test "$C/coupure.log" --mode=coupure "--dossier=$C"; COUPE=$DERNIER
attendre_fichier "$C/combat_coupure" 60; resultat "combat lancé" $?
# 20 s et non 12 : ENet ne vérifie le délai maximal (8 s) qu’à chaque renvoi, dont
# l’intervalle double ; selon le RTT mesuré, une coupure de 12 s pouvait passer inaperçue.
kill -STOP $COUPE; sleep 20; kill -CONT $COUPE
wait $COUPE
grep -q "PASS RECONNEXION" "$C/coupure.log"; resultat "reconnexion automatique (tentatives toutes les 3 s)" $?
grep -q "ETAT reconnexion" "$C/coupure.log"; resultat "bandeau de reconnexion affiché" $?
grep -q "PASS ABSENT_VU" "$C/hote.log"; resultat "absence vue par l'hôte" $?
kill -9 $HOTE 2>/dev/null; kill $SERVEUR 2>/dev/null; wait $SERVEUR 2>/dev/null

echo "== ENet : client d'une ancienne version"
V="$TMP/version"; mkdir -p "$V"
serveur "$V/serveur.log"
client version_test "$V/client.log"; wait $DERNIER
grep -q "PASS VERSION" "$V/client.log"; resultat "refus de version avec message" $?
kill $SERVEUR 2>/dev/null; wait $SERVEUR 2>/dev/null

echo
if [ $ECHECS -eq 0 ]; then echo "TOUS LES TESTS : OK"; else echo "ÉCHECS : $ECHECS (journaux dans $TMP)"; fi
exit $ECHECS
