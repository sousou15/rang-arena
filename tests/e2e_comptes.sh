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
# Jusqu'à 30 s : depuis la 0.8, le serveur charge les modèles 3D au démarrage.
n=0
until grep -q "Catalogue de l'API conforme" "$TMP/serveur.log" || [ $n -ge 300 ]; do sleep 0.1; n=$((n + 1)); done
grep -q "Catalogue de l'API conforme" "$TMP/serveur.log"; resultat "catalogue de l'API vérifié" $?

echo "== Duel : Kinnik de joueur1 contre Silex de joueur2, joueur2 tué en combat puis relancé"
client "$TMP/hote.log" --mode=hote --email=joueur1@rang.test --classe=kinnik; HOTE=$DERNIER
sleep 1
client "$TMP/invite.log" --mode=invite --email=joueur2@rang.test --classe=silex; INVITE=$DERNIER
attendre "$TMP/combat_invite" 90; resultat "connexion, ticket, salon et combat" $?
grep -q "PASS PERSONNALISATION true" "$TMP/hote.log" && grep -q "PASS FICHE_SERVEUR" "$TMP/hote.log"
resultat "sorts et couleur personnalisés appliqués par le serveur" $?
grep -q "PASS CLASSE kinnik" "$TMP/hote.log" && grep -q "PASS CLASSE silex" "$TMP/invite.log" \
	&& ! grep -q "Personnage ou sorts invalides" "$TMP/hote.log" "$TMP/invite.log" "$TMP/serveur.log"
resultat "personnages Kinnik et Silex créés par l'API et acceptés par le serveur" $?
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

echo "== Entraînement de joueur5 (Zoeth) contre un bot Zoeth"
XDG_DATA_HOME="$TMP/donnees_zoeth" client "$TMP/zoeth.log" --mode=entrainement --email=joueur5@rang.test --classe=zoeth --ennemi=zoeth; wait $DERNIER
grep -q "PASS CLASSE zoeth" "$TMP/zoeth.log" && grep -q "PASS HISTORIQUE" "$TMP/zoeth.log"
resultat "Zoeth contre l'IA Zoeth, résultat enregistré" $?

echo "== Entraînement de joueur6 (Kinnik) contre un bot Silex"
XDG_DATA_HOME="$TMP/donnees_kinnik" client "$TMP/kinnik.log" --mode=entrainement --email=joueur6@rang.test --classe=kinnik --ennemi=silex; wait $DERNIER
grep -q "PASS CLASSE kinnik" "$TMP/kinnik.log" && grep -q "PASS HISTORIQUE" "$TMP/kinnik.log"
resultat "Kinnik contre l'IA Silex, résultat enregistré" $?

echo "== Entraînement de joueur7 (Syro) contre un bot Syro : invocations des deux côtés"
XDG_DATA_HOME="$TMP/donnees_syro" client "$TMP/syro.log" --mode=entrainement --email=joueur7@rang.test --classe=syro --ennemi=syro; wait $DERNIER
grep -q "PASS CLASSE syro" "$TMP/syro.log" && grep -q "PASS HISTORIQUE" "$TMP/syro.log"
resultat "Syro contre l'IA Syro, résultat enregistré sans créature" $?

echo "== Amis : joueur9 ajoute joueur10, présence, invitation et salon (v0.6.3)"
ami() { # log arguments...
	local log=$1
	shift
	"$GODOT" --headless --path . res://tests/e2e_amis_test.tscn -- "--port=$PORT" "--api=$API_URL" "--dossier=$TMP" "$@" > "$log" 2>&1 &
	DERNIER=$!
	PIDS+=("$DERNIER")
}
rm -f "$TMP/tag_ami" "$TMP/reco_fini"
XDG_DATA_HOME="$TMP/donnees_ami_invite" ami "$TMP/ami_invite.log" --mode=invite --email=joueur10@rang.test; INVITE=$DERNIER
XDG_DATA_HOME="$TMP/donnees_ami_hote" ami "$TMP/ami_hote.log" --mode=hote --email=joueur9@rang.test; HOTE=$DERNIER
wait $HOTE; c1=$?
wait $INVITE; c2=$?
grep -q "PASS LOBBY" "$TMP/ami_hote.log" && grep -q "PASS LOBBY" "$TMP/ami_invite.log"
resultat "connexion permanente au serveur de jeu dès le menu" $?
grep -q "PASS ACCEPTATION" "$TMP/ami_invite.log"; resultat "demande d'ami reçue et acceptée (cloche)" $?
grep -q "PASS PRESENCE en ligne" "$TMP/ami_hote.log"; resultat "présence « en ligne » de l'ami" $?
grep -q "PASS INVITATION" "$TMP/ami_invite.log" && grep -q "PASS SALON_AMI" "$TMP/ami_invite.log" && [ $c2 -eq 0 ]
resultat "invitation reçue et salon rejoint" $?
grep -q "PASS PRESENCE en salon" "$TMP/ami_hote.log" && [ $c1 -eq 0 ]; resultat "présence « en salon » mise à jour" $?
grep -q "PASS RECO_SALON" "$TMP/ami_invite.log"; resultat "compte reconnecté dans le salon : présence de l'ami rétablie" $?

echo "== Serveur de jeu arrêté puis relancé pendant que joueur4 est au menu"
XDG_DATA_HOME="$TMP/donnees_lobby" ami "$TMP/lobby.log" --mode=lobby --email=joueur4@rang.test; LOBBY=$DERNIER
attendre "$TMP/lobby_pret" 60
kill $SERVEUR 2>/dev/null; wait $SERVEUR 2>/dev/null
sleep 6
"$GODOT" --headless --path . -- --serveur "--port=$PORT" "--donnees=$TMP/serveur" > "$TMP/serveur2.log" 2>&1 &
SERVEUR=$!
PIDS+=("$SERVEUR")
wait $LOBBY; c=$?
grep -q "PASS COUPURE_DISCRETE" "$TMP/lobby.log"; resultat "coupure au menu : indicateur discret, pas de bandeau" $?
grep -q "PASS LOBBY_RETABLI" "$TMP/lobby.log" && [ $c -eq 0 ]; resultat "reconnexion automatique avec un nouveau ticket" $?

# Après le redémarrage du serveur : joueur5 n'est plus dans son salon d'entraînement.
echo "== Entraînement de joueur5 (Mili) contre un bot Mili : échanges, poussées et attractions"
XDG_DATA_HOME="$TMP/donnees_mili" client "$TMP/mili.log" --mode=entrainement --email=joueur5@rang.test --classe=mili --ennemi=mili; wait $DERNIER
grep -q "PASS CLASSE mili" "$TMP/mili.log" && grep -q "PASS HISTORIQUE" "$TMP/mili.log"
resultat "Mili contre l'IA Mili, résultat enregistré" $?

echo "== Écrans Personnages et Création de joueur7 (v0.6.4)"
XDG_DATA_HOME="$TMP/donnees_personnages" timeout 300 "$GODOT" --headless --path . res://tests/personnages_test.tscn -- "--api=$API_URL" --email=joueur7@rang.test > "$TMP/personnages.log" 2>&1
code=$?
grep -E "^(PASS|FAIL) " "$TMP/personnages.log" | sed 's/^/    /'
grep -q "PERSONNAGES : OK" "$TMP/personnages.log" && [ $code -eq 0 ]
resultat "création, sélection, couleurs et suppression via l'API" $?

echo "== Connexion de joueur8 : erreurs sous les champs et chargement (v0.6.5)"
XDG_DATA_HOME="$TMP/donnees_interactions" timeout 300 "$GODOT" --headless --path . res://tests/interactions_test.tscn -- "--api=$API_URL" --email=joueur8@rang.test > "$TMP/interactions.log" 2>&1
code=$?
grep -E "^(PASS|FAIL) " "$TMP/interactions.log" | sed 's/^/    /'
grep -q "INTERACTIONS : OK" "$TMP/interactions.log" && [ $code -eq 0 ]
resultat "erreurs de connexion, chargement et accueil du compte" $?

ls "$TMP/serveur/attente" 2>/dev/null | grep -q . && echo "  (résultats encore en attente côté serveur)"
kill $SERVEUR 2>/dev/null
echo
if [ $ECHECS -eq 0 ]; then echo "BOUT EN BOUT : OK"; else echo "BOUT EN BOUT : $ECHECS échec(s)"; fi
exit $ECHECS
