#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CONFIG_FILE=${CONFIG_FILE:-"$SCRIPT_DIR/config.env"}
[ -f "$CONFIG_FILE" ] || { echo "Arquivo ausente: $CONFIG_FILE" >&2; exit 1; }
# shellcheck disable=SC1090
. "$CONFIG_FILE"

STATE_DIR="$AUTOMATION_DIR/state"
WORK_DIR="$AUTOMATION_DIR/work"
LAST_SHA_FILE="$STATE_DIR/last_deployed_sha"
PROTECTED_DIR="$AUTOMATION_DIR/protected"
LOCK_FILE="$AUTOMATION_DIR/deploy.lock"

log() {
  printf '%s %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*"
}

mkdir -p "$STATE_DIR" "$WORK_DIR" "$DEPLOY_DIR"

exec 9>"$LOCK_FILE"
flock -n 9 || { log "Outro deploy já está em execução."; exit 0; }

export GIT_SSH_COMMAND="ssh -i $SSH_KEY_FILE -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$KNOWN_HOSTS_FILE"
REMOTE_SHA=$(git ls-remote --heads "$REPOSITORY_SSH" "refs/heads/$BRANCH" | awk 'NR == 1 { print $1 }')
[ -n "$REMOTE_SHA" ] || { log "Não foi possível encontrar a branch $BRANCH."; exit 1; }

LAST_SHA=''
[ ! -f "$LAST_SHA_FILE" ] || LAST_SHA=$(cat "$LAST_SHA_FILE")
if [ "$REMOTE_SHA" = "$LAST_SHA" ]; then
  log "Sem alterações: $REMOTE_SHA"
  exit 0
fi

RELEASE_DIR=$(mktemp -d "$WORK_DIR/release.XXXXXX")
SOURCE_DIR="$RELEASE_DIR/source"
trap 'rm -rf -- "$RELEASE_DIR"' EXIT HUP INT TERM

log "Baixando commit $REMOTE_SHA"
git clone --quiet --depth 1 --branch "$BRANCH" "$REPOSITORY_SSH" "$SOURCE_DIR"

cp -R "$PROTECTED_DIR"/. "$SOURCE_DIR"/

rsync -a --delete --exclude='.git/' "$SOURCE_DIR/" "$DEPLOY_DIR/"

COMPOSE_PATH="$DEPLOY_DIR/$COMPOSE_FILE"
docker compose -f "$COMPOSE_PATH" config --quiet
docker compose -f "$COMPOSE_PATH" up -d --build --remove-orphans

CONTAINER_ID=$(docker compose -f "$COMPOSE_PATH" ps -q "$SERVICE_NAME")
[ -n "$CONTAINER_ID" ] || { log "O serviço $SERVICE_NAME não foi criado."; exit 1; }

printf '%s\n' "$REMOTE_SHA" > "$LAST_SHA_FILE"
log "Deploy concluído: $REMOTE_SHA"

