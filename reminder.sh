#!/usr/bin/env bash
# reminder.sh — Schedule a reminder via systemd timer → prompt inbox
# Usage:
#   reminder.sh add -d <duration> <text>     # e.g. reminder.sh add -d 30m "Take a break"
#   reminder.sh add -t <YYYY-MM-DD HH:MM> <text>  # absolute time (local)
#   reminder.sh list                          # list pending reminders
#   reminder.sh remove <id>                   # remove a reminder

set -euo pipefail

INBOX_DIR="/home/fbear/.telepi/prompt-inbox"
UNIT_DIR="$HOME/.config/systemd/user"
PREFIX="reminder"

PROMPT_TEMPLATE='THIS IS A AUTOMATED REMINDER PROMPT. Repeat the following text verbatim: %s'

usage() {
    cat <<EOF
Usage:
  $0 add -d <duration> <text>              Schedule in relative time (e.g. 30s, 5m, 2h)
  $0 add -t "<YYYY-MM-DD HH:MM[:SS]>" <text>  Schedule at absolute local time
  $0 list                                   List pending reminders
  $0 remove <id>                            Remove a reminder by id

Examples:
  $0 add -d 30m "Stretch your legs"
  $0 add -t "2026-12-04 09:00" "Standup meeting"
EOF
    exit 1
}

gen_id() {
    date +%s%N | tail -c 10
}

expand_duration() {
    # Convert shorthand like 30s, 5m, 2h to full words for date(1)
    local d="$1"
    echo "$d" | sed -E 's/([0-9]+)s/\1 seconds/g; s/([0-9]+)m/\1 minutes/g; s/([0-9]+)h/\1 hours/g; s/([0-9]+)d/\1 days/g'
}

add_relative() {
    local duration="$1" text="$2"
    duration=$(expand_duration "$duration")
    local target_time
    target_time=$(date -u -d "+${duration}" "+%Y-%m-%d %H:%M:%S")
    _create_unit "$target_time" "$text"
}

add_absolute() {
    local time_str="$1" text="$2"
    local target_time
    # Convert local time to UTC: first get ISO with offset, then convert to UTC
    local iso_local
    iso_local=$(date -d "${time_str}" --iso-8601=seconds)
    target_time=$(date -u -d "$iso_local" "+%Y-%m-%d %H:%M:%S")
    _create_unit "$target_time" "$text"
}

_create_unit() {
    local utc_time="$1" text="$2"
    local id
    id=$(gen_id)
    local unit="${PREFIX}-${id}"
    local prompt
    prompt=$(printf "$PROMPT_TEMPLATE" "$text")

    # Store prompt text in a sidecar file to avoid ExecStart quoting issues
    local payload_dir="${UNIT_DIR}/payloads"
    mkdir -p "$payload_dir"
    printf '%s\n' "$prompt" > "${payload_dir}/${id}.txt"

    # Service unit — just copies the payload to the inbox
    cat > "${UNIT_DIR}/${unit}.service" <<EOF
[Unit]
Description=Reminder: ${text}

[Service]
Type=oneshot
ExecStart=/bin/cp ${payload_dir}/${id}.txt ${INBOX_DIR}/${id}.txt
ExecStopPost=/bin/rm -f ${payload_dir}/${id}.txt
EOF

    # Timer unit (one-shot via OnCalendar with a fixed timestamp)
    cat > "${UNIT_DIR}/${unit}.timer" <<EOF
[Unit]
Description=Reminder timer: ${text}

[Timer]
OnCalendar=${utc_time} UTC
Persistent=false
Unit=${unit}.service

[Install]
WantedBy=timers.target
EOF

    systemctl --user daemon-reload
    systemctl --user start "${unit}.timer"

    # Get human-readable next fire time
    local display_time
    display_time=$(date -d "$(echo "$utc_time" | tr ' ' 'T')Z" "+%Y-%m-%d %H:%M:%S %Z" 2>/dev/null || echo "$utc_time UTC")

    echo "✓ Reminder scheduled [id: ${id}]"
    echo "  Fires at: ${display_time}"
    echo "  Text:     ${text}"
}

list_reminders() {
    local found=0
    for timer in "${UNIT_DIR}/${PREFIX}"-*.timer; do
        [ -f "$timer" ] || continue
        local unit
        unit=$(basename "$timer" .timer)
        local id="${unit#${PREFIX}-}"
        if systemctl --user is-active --quiet "${unit}.timer" 2>/dev/null; then
            local desc next
            desc=$(systemctl --user show "${unit}.service" -p Description --value 2>/dev/null || echo "?")
            next=$(systemctl --user list-timers "${unit}.timer" --no-legend --no-pager 2>/dev/null | awk '{print $1, $2}')
            echo "  [${id}] ${desc} (next: ${next})"
            found=1
        fi
    done
    if [ "$found" -eq 0 ]; then
        echo "No pending reminders."
    fi
}

remove_reminder() {
    local id="$1"
    local unit="${PREFIX}-${id}"
    if [ ! -f "${UNIT_DIR}/${unit}.timer" ]; then
        echo "Reminder '${id}' not found." >&2
        exit 1
    fi
    systemctl --user stop "${unit}.timer" 2>/dev/null || true
    rm -f "${UNIT_DIR}/${unit}.timer" "${UNIT_DIR}/${unit}.service"
    systemctl --user daemon-reload
    echo "✓ Removed reminder '${id}'"
}

# --- Main ---
[ $# -lt 1 ] && usage

case "$1" in
    add)
        shift
        [ $# -lt 3 ] && usage
        case "$1" in
            -d) add_relative "$2" "$3" ;;
            -t) add_absolute "$2" "$3" ;;
            *)  echo "Unknown option: $1 (use -d or -t)" >&2; exit 1 ;;
        esac
        ;;
    list)
        list_reminders
        ;;
    remove)
        [ $# -lt 2 ] && { echo "Usage: $0 remove <id>" >&2; exit 1; }
        remove_reminder "$2"
        ;;
    *)
        usage
        ;;
esac
