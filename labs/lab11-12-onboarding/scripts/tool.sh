#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() {
    cat <<'USAGE'
Usage:
  ./tool.sh disk
  ./tool.sh users
  ./tool.sh check <user>
  sudo ./tool.sh newuser <user>
  ./tool.sh -h
  ./tool.sh            (interactive menu)
USAGE
}

validate_user() {
    local user="${1:-}"
    if [[ -z "$user" ]]; then
        echo "tool.sh: give a user name, for example: tool.sh check dabenova" >&2
        exit 2
    fi
    if [[ ! "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
        echo "tool.sh: user name must be 3-16 lowercase letters or digits, got '$user'" >&2
        exit 2
    fi
}

cmd_disk() {
    df -h
}

cmd_users() {
    who
}

cmd_check() {
    local user="${1:-}"
    validate_user "$user"
    id "$user"
}

cmd_newuser() {
    local user="${1:-}"
    validate_user "$user"

    if [[ "$(id -u)" -ne 0 ]]; then
        echo "tool.sh: run with sudo to create accounts; nothing changed." >&2
        exit 1
    fi

    if id "$user" &>/dev/null; then
        echo "tool.sh: account '$user' already exists; nothing changed." >&2
        exit 3
    fi

    getent group staff >/dev/null || groupadd staff
    useradd -m -s /bin/bash -G staff "$user"
    chmod 750 "/home/$user"
    passwd "$user"
    chage -d 0 "$user"
    echo "tool.sh: onboarded '$user' (groups: $user, staff; home 750; password change required at first login)."
}

show_menu() {
    echo "=== Admin Tool Menu ==="
    echo "1) disk    - Show disk usage"
    echo "2) users   - Who is logged on"
    echo "3) check   - Show one account and its groups"
    echo "4) newuser - Onboard a new employee"
    echo "q) quit"
    read -r -p "Select entry: " choice
    case "$choice" in
        1|disk) cmd_disk ;;
        2|users) cmd_users ;;
        3|check)
            read -r -p "Enter username: " u
            cmd_check "$u"
            ;;
        4|newuser)
            read -r -p "Enter username: " u
            cmd_newuser "$u"
            ;;
        q|quit) exit 0 ;;
        *)
            echo "tool.sh: '$choice' is not an entry. Use disk, users, check or newuser." >&2
            usage >&2
            exit 2
            ;;
    esac
}

action="${1:-}"
if [[ -z "$action" ]]; then
    show_menu
    exit 0
fi

case "$action" in
    -h|--help)
        usage
        exit 0
        ;;
    disk)
        cmd_disk
        ;;
    users)
        cmd_users
        ;;
    check)
        cmd_check "${2:-}"
        ;;
    newuser)
        cmd_newuser "${2:-}"
        ;;
    *)
        echo "tool.sh: '$action' is not an entry. Use disk, users, check or newuser." >&2
        usage >&2
        exit 2
        ;;
esac
