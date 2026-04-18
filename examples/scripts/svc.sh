#!/bin/bash
#
# svc.sh — start/stop RaccoonNest services and profiles.
#
# Reads /root/scripts/svc-config.yml for service + profile definitions.
# Services are addressed by their docker container name.
# Profiles are groups of services started/stopped together.
#
# Usage:
#   svc.sh status              — show all configured services and current state
#   svc.sh status <name>       — show one service's state
#   svc.sh start <name>        — start one service or profile
#   svc.sh stop <name>         — stop one service or profile
#   svc.sh restart <name>      — restart one service
#
# See runbook: plan/60-runbooks/on-demand-services.md

set -euo pipefail

CONFIG="/root/scripts/svc-config.yml"

if [ ! -f "$CONFIG" ]; then
    echo "Config not found at $CONFIG" >&2
    echo "Create one — see plan/60-runbooks/on-demand-services.md for example" >&2
    exit 1
fi

# Helper: get the list of containers in a profile
profile_containers() {
    local prof="$1"
    yq -r ".profiles.${prof}[]?" "$CONFIG" 2>/dev/null
}

# Helper: get the container name for a service
service_container() {
    local svc="$1"
    yq -r ".services.${svc}.container // \"\"" "$CONFIG" 2>/dev/null
}

# Helper: list all defined services
all_services() {
    yq -r ".services | keys | .[]" "$CONFIG" 2>/dev/null
}

# Helper: list all profiles
all_profiles() {
    yq -r ".profiles | keys | .[]" "$CONFIG" 2>/dev/null
}

# Check yq availability
if ! command -v yq > /dev/null 2>&1; then
    echo "yq is required: sudo wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/local/bin/yq && sudo chmod +x /usr/local/bin/yq" >&2
    exit 1
fi

# What kind of name is "$1"? service, profile, or unknown?
classify() {
    local name="$1"
    for p in $(all_profiles); do
        [ "$p" = "$name" ] && { echo "profile"; return; }
    done
    for s in $(all_services); do
        [ "$s" = "$name" ] && { echo "service"; return; }
    done
    echo "unknown"
}

# --- Status display ---

show_status() {
    local target="${1:-}"
    if [ -z "$target" ]; then
        echo "=== Services ==="
        for svc in $(all_services); do
            container=$(service_container "$svc")
            if [ -n "$container" ]; then
                state=$(docker inspect -f '{{.State.Status}}' "$container" 2>/dev/null || echo "absent")
                printf "  %-20s %s (container: %s)\n" "$svc" "$state" "$container"
            fi
        done
        echo
        echo "=== Profiles ==="
        for prof in $(all_profiles); do
            services=$(profile_containers "$prof" | tr '\n' ' ')
            printf "  %-20s %s\n" "$prof" "$services"
        done
    else
        kind=$(classify "$target")
        case "$kind" in
            service)
                container=$(service_container "$target")
                state=$(docker inspect -f '{{.State.Status}}' "$container" 2>/dev/null || echo "absent")
                echo "$target: $state"
                ;;
            profile)
                for svc in $(profile_containers "$target"); do
                    show_status "$svc"
                done
                ;;
            *)
                echo "Unknown: $target" >&2
                exit 1
                ;;
        esac
    fi
}

# --- Start/stop ---

do_start() {
    local target="$1"
    kind=$(classify "$target")
    case "$kind" in
        service)
            container=$(service_container "$target")
            echo "Starting $target ($container)..."
            docker start "$container" || { echo "Start failed" >&2; exit 1; }
            ;;
        profile)
            for svc in $(profile_containers "$target"); do
                do_start "$svc"
            done
            ;;
        *)
            echo "Unknown: $target" >&2; exit 1 ;;
    esac
}

do_stop() {
    local target="$1"
    kind=$(classify "$target")
    case "$kind" in
        service)
            container=$(service_container "$target")
            echo "Stopping $target ($container)..."
            docker stop "$container" || { echo "Stop failed" >&2; exit 1; }
            ;;
        profile)
            for svc in $(profile_containers "$target"); do
                do_stop "$svc"
            done
            ;;
        *)
            echo "Unknown: $target" >&2; exit 1 ;;
    esac
}

do_restart() {
    local target="$1"
    do_stop "$target"
    sleep 2
    do_start "$target"
}

# --- Main ---

case "${1:-}" in
    status)
        shift
        show_status "${1:-}"
        ;;
    start)
        shift
        [ -z "${1:-}" ] && { echo "Usage: svc.sh start <name>" >&2; exit 1; }
        do_start "$1"
        ;;
    stop)
        shift
        [ -z "${1:-}" ] && { echo "Usage: svc.sh stop <name>" >&2; exit 1; }
        do_stop "$1"
        ;;
    restart)
        shift
        [ -z "${1:-}" ] && { echo "Usage: svc.sh restart <name>" >&2; exit 1; }
        do_restart "$1"
        ;;
    -h|--help|help|"")
        cat <<EOF
Usage:
  svc.sh status              — show all services and profiles
  svc.sh status <name>       — show one service or profile
  svc.sh start <name>        — start a service or profile
  svc.sh stop <name>         — stop a service or profile
  svc.sh restart <name>      — restart a service or profile

Names can be either a service (defined in svc-config.yml under services:)
or a profile (defined under profiles:). Profiles operate on all member services.

See: plan/60-runbooks/on-demand-services.md
EOF
        ;;
    *)
        echo "Unknown command: $1" >&2; exit 1 ;;
esac
