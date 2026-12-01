#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CONFIG_FILE=${CONFIG_FILE:-"$SCRIPT_DIR/config.env"}
[ -f "$CONFIG_FILE" ] || { echo "Arquivo ausente: $CONFIG_FILE" >&2; exit 1; }
# shellcheck disable=SC1090
. "$CONFIG_FILE"

mkdir -p "$AUTOMATION_DIR/logs"
CRON_LINE="$CRON_SCHEDULE $AUTOMATION_DIR/deploy.sh >> $AUTOMATION_DIR/logs/deploy.log 2>&1"
CURRENT_CRONTAB=$(crontab -l 2>/dev/null || true)

if printf '%s\n' "$CURRENT_CRONTAB" | grep -Fqx "$CRON_LINE"; then
  echo "O agendamento já existe."
  exit 0
fi

{
  printf '%s\n' "$CURRENT_CRONTAB"
  printf '%s\n' "$CRON_LINE"
} | sed '/^[[:space:]]*$/d' | crontab -

echo "Agendamento instalado: $CRON_LINE"

