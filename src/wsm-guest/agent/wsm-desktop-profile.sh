#!/bin/sh
# Journal recognized WSM overrides before removing them. Rollback preserves edits
# made after the profile was applied.
set -eu
umask 077
state="$HOME/Library/Application Support/WSM Desktop/profile-v1"

remember_and_clear() {
    domain=$1 name=$2 type=$3 original=$4
    current=$(defaults read "$domain" "$name" 2>/dev/null) || return 0
    case "$type:$original:$current" in
        bool:true:1|bool:false:0|float:86400:86400|float:86400:86400.0|float:0:0|float:0:0.0) ;;
        *) return 0 ;;
    esac
    touch "$state/$domain.$name"
    defaults delete "$domain" "$name"
}

restore_key() {
    domain=$1 name=$2 type=$3 original=$4
    saved="$state/$domain.$name"
    if [ -f "$saved" ]; then
        if ! defaults read "$domain" "$name" >/dev/null 2>&1; then
            defaults write "$domain" "$name" "-$type" "$original"
        fi
        rm -f "$saved"
    fi
}

dock_keys() {
    "$1" com.apple.dock autohide bool true
    "$1" com.apple.dock autohide-time-modifier float 0
    "$1" com.apple.dock no-bouncing bool true
    "$1" com.apple.dock launchanim bool false
    "$1" com.apple.dock autohide-delay float 86400
}

case "$1" in
    apply)
        [ ! -e "$state/applied" ] && [ ! -e "$state/rolled-back" ] || exit 0
        mkdir -p "$state"
        case "$(defaults read com.apple.dock autohide-delay 2>/dev/null || true)" in
            86400|86400.0) touch "$state/wsm-dock" ;;
        esac
        if [ -f "$state/wsm-dock" ]; then
            dock_keys remember_and_clear
            killall Dock 2>/dev/null || true
        fi
        if [ -f "$state/wsm-dock" ] || [ -f /Library/WSM/trim-version ]; then
            remember_and_clear com.apple.finder CreateDesktop bool false
            if [ -f "$state/com.apple.finder.CreateDesktop" ]; then
                killall Finder 2>/dev/null || true
            fi
        fi
        touch "$state/applied"
        ;;
    rollback)
        [ -d "$state" ] && [ ! -f "$state/rolled-back" ] || exit 0
        dock_keys restore_key
        restore_key com.apple.finder CreateDesktop bool false
        killall Dock 2>/dev/null || true
        killall Finder 2>/dev/null || true
        touch "$state/rolled-back"
        ;;
    *) printf 'Usage: %s apply|rollback\n' "$0" >&2; exit 2 ;;
esac
