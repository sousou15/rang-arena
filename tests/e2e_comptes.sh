#!/usr/bin/env bash
# Rang Arena v0.6 — bout en bout avec l'API réelle (FastAPI + PostgreSQL).
# Prérequis : l'API tourne (docker compose up -d --wait dans rang-arena-backend)
# et les comptes de démonstration existent (python -m scripts.seed).
#   GODOT=~/apps/godot/Godot_v4.7.2-stable_linux.x86_64 ./tests/e2e_comptes.sh
# Variables : API_URL (http://127.0.0.1:8000), RANG_SERVER_KEY (clé de développement
# du .env par défaut), PORT (7792).
# Chaque compte ne se connecte qu'une fois par exécution (limite de 12 connexions/h par compte).

set -u
GODOT="${GODOT:-godot}"
PORT="${PORT:-7792}"
API_URL="${API_URL:-http://127.0.0.1:8000}"
export RANG_SERVER_KEY="${RANG_SERVER_KEY:-rang-local-result-key-not-for-production-2026}"
export RANG_API_URL="$API_URL"
cd "$(dirname "$0")/.."
TMP="$(mktemp -d /tmp/rang_e2e_XXXXXX)"
export XDG_DATA_HOME="$TMP/donnees"
mkdir -p "$XDG_DATA_HOME"
ECHECS=0
PIDS=()
trap 'for p in "${PIDS[@]:-}"; do kill -9 "$p" 2>/dev/null; done' EXIT

resultat() {
	if [ "$2" -eq 0 ]; then echo "  [OK]    $1"; else echo "  [ÉCHEC] $1 (voir $TMP)"; ECHECS=$((ECHECS + 1)); fi
}
client() { # log arguments...
	local log=$1
	shift
	"$GODOT" --headless --path . res://tests/e2e_compte_test.tscn -- "--port=$PORT" "--api=$API_URL" "--dossier=$TMP" "$@" > "$log" 2>&1 &
	DERNIER=$!
	PIDS+=("$DERNIER")
}
attendre() { # fichier secondes
	local n=0
	while [ ! -f "$1" ] && [ $n -lt $(( $2 * 10 )) ]; do sleep 0.1; n=$((n + 1)); done
	[ -f "$1" ]
}

echo "API : $API_URL  ·  journaux : $TMP"
curl -sf "$API_URL/health" > /dev/null; resultat "API joignable" $?

echo "== Serveur sans clé : refus de démarrer"
env -u RANG_SERVER_KEY timeout 60 "$GODOT" --headless --path . -- --serveur "--port=$PORT" > "$TMP/sans_cle.log" 2>&1
[ $? -ne 0 ] && grep -q "RANG_SERVER_KEY" "$TMP/sans_cle.log"; resultat "clé serveur obligatoire" $?

echo "== Serveur avec comptes"
"$GODOT" --headless --path . -- --serveur "--port=$PORT" "--donnees=$TMP/serveur" > "$TMP/serveur.log" 2>&1 &
SERVEUR=$!
PIDS+=("$SERVEUR")
sleep 3
grep -q "Catalogue de l'API conforme" "$TMP/serveur.log"; resultat "catalogue de l'API vérifié" $?

echo "== Duel joueur1 contre joueur2, joueur2 tué en combat puis relancé"
client "$TMP/hote.log" --mode=hote --email=joueur1@rang.test; HOTE=$DERNIER
sleep 1
client "$TMP/invite.log" --mode=invite --email=joueur2@rang.test; INVITE=$DERNIER
attendre "$TMP/combat_invite" 90; resultat "connexion, ticket, salon et combat" $?
grep -q "PASS PERSONNALISATION true" "$TMP/hote.log" && grep -q "PASS FICHE_SERVEUR" "$TMP/hote.log"
resultat "sorts et couleur personnalisés appliqués par le serveur" $?
sleep 2
kill -9 $INVITE 2>/dev/null; wait $INVITE 2>/dev/null
sleep 4
client "$TMP/reprise.log" --mode=reprise; REPRISE=$DERNIER
attendre "$TMP/reprise_ok" 60; resultat "fermeture du jeu puis reprise automatique (compte et partie)" $?
wait $HOTE; c1=$?
wait $REPRISE; c2=$?
grep -q "PASS HISTORIQUE" "$TMP/hote.log" && [ $c1 -eq 0 ]; resultat "résultat officiel dans l'historique de joueur1" $?
grep -q "PASS HISTORIQUE" "$TMP/reprise.log" && [ $c2 -eq 0 ]; resultat "résultat officiel dans l'historique de joueur2" $?

echo "== Entraînement de joueur3 contre un Farba"
# Données user:// séparées : un nouveau client sur un autre poste.
XDG_DATA_HOME="$TMP/donnees_entrainement" client "$TMP/entrainement.log" --mode=entrainement --email=joueur3@rang.test; wait $DERNIER
grep -q "PASS HISTORIQUE" "$TMP/entrainement.log"; resultat "entraînement enregistré (hors statistiques)" $?

ls "$TMP/serveur/attente" 2>/dev/null | grep -q . && echo "  (résultats encore en attente côté serveur)"
kill $SERVEUR 2>/dev/null
echo
if [ $ECHECS -eq 0 ]; then echo "BOUT EN BOUT : OK"; else echo "BOUT EN BOUT : $ECHECS échec(s)"; fi
exit $ECHECS
