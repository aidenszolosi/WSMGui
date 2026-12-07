#!/bin/sh
# Journal recognized WSM overrides before removing them. Rollback preserves edits
# made after the profile was applied.
set -eu
umask 077
state="$HOME/Library/Application Support/WSM Desktop/profile-v1"
case "$1" in
    apply) ;;
    rollback) [ -d "$state" ] || exit 0 ;;
    *) printf 'Usage: %s apply|rollback\n' "$0" >&2; exit 2 ;;
esac
mkdir -p "$state"
lock="$state/.profile-lock"
if ! mkdir "$lock"; then
    printf 'Desktop profile is busy or has an interrupted lock at %s\n' "$lock" >&2
    exit 1
fi
trap 'rmdir "$lock"' EXIT
trap 'exit 1' HUP INT TERM

remember_and_clear() {
    domain=$1 name=$2 type=$3 original=$4
    current=$(defaults read "$domain" "$name" 2>/dev/null) || return 0
    case "$type:$original:$current" in
        bool:true:1|bool:true:true|bool:false:0|bool:false:false|float:86400:86400|float:86400:86400.0|float:0:0|float:0:0.0|float:0.001:0.001|float:0.001:0.0010|string:scale:scale|int:1:1) ;;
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

desktop_ux_v2_keys() {
    "$1" NSGlobalDomain NSAutomaticWindowAnimationsEnabled bool false
    "$1" NSGlobalDomain NSWindowResizeTime float 0.001
    "$1" com.apple.WindowManager StandardHideWidgets bool true
    "$1" com.apple.WindowManager StageManagerHideWidgets bool true
    "$1" com.apple.WindowManager EnableStandardClickToShowDesktop bool false
    "$1" com.apple.WindowManager EnableTilingByEdgeDrag bool false
    "$1" com.apple.WindowManager EnableTopTilingByEdgeDrag bool false
    "$1" com.apple.WindowManager EnableTilingOptionAccelerator bool false
    "$1" com.apple.dock mineffect string scale
    "$1" com.apple.dock show-recents bool false
}

restore_desktop_agents() {
    uid=$(id -u)
    disabled=$(launchctl print-disabled "gui/$uid" 2>/dev/null || true)
    for job in com.apple.notificationcenterui.agent com.apple.chronod; do
        if printf '%s\n' "$disabled" | grep -q "\"$job\" => disabled"; then
            touch "$state/launchd.$job"
            launchctl enable "gui/$uid/$job" 2>/dev/null || true
            launchctl kickstart -k "gui/$uid/$job" 2>/dev/null || true
        fi
    done
}

rollback_desktop_agents() {
    uid=$(id -u)
    for job in com.apple.notificationcenterui.agent com.apple.chronod; do
        if [ -f "$state/launchd.$job" ]; then
            launchctl disable "gui/$uid/$job" 2>/dev/null || true
            rm -f "$state/launchd.$job"
        fi
    done
}

restart_finder() {
    # Finder's launch agent can stay stopped after a plain kill on the WSM guest.
    launchctl kickstart -k "gui/$(id -u)/com.apple.Finder"
}

wallpaper_osascript() {
    if [ -n "${SSH_CONNECTION:-}" ]; then
        # Wallpaper belongs to the logged-in user's graphical bootstrap session.
        sudo -n /bin/launchctl asuser "$(id -u)" /usr/bin/sudo -n -u "$(id -un)" /usr/bin/osascript "$@"
    else
        osascript "$@"
    fi
}

desktop_wallpaper() {
    wallpaper_osascript -l JavaScript - "$1" "$state" "$HOME/Library/Application Support/WSM/backdrop.png" <<'JXA'
ObjC.import("AppKit");

function run(args) {
    const mode = args[0];
    const journal = args[1] + "/wallpaper-applied";
    const backdrop = args[2];
    const files = $.NSFileManager.defaultManager;
    if (mode === "rollback" && !files.fileExistsAtPath(journal)) return;
    const screen = $.NSScreen.mainScreen;
    if (!screen || screen.isNil()) throw Error("The desktop screen is unavailable");
    const workspace = $.NSWorkspace.sharedWorkspace;
    const currentURL = workspace.desktopImageURLForScreen(screen);
    const hasImage = currentURL && !currentURL.isNil();
    const current = hasImage ? ObjC.unwrap(currentURL.path) : "";
    const backdropURL = $.NSURL.fileURLWithPath(backdrop);

    function setImage(url) {
        return workspace.setDesktopImageURLForScreenOptionsError(url, screen, $.NSDictionary.dictionary, null);
    }

    if (mode === "rollback") {
        const data = files.contentsAtPath(journal);
        const applied = ObjC.unwrap($.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding));
        if (hasImage && ObjC.unwrap(currentURL.URLByResolvingSymlinksInPath.path) === applied) {
            if (!files.isReadableFileAtPath(backdrop)) throw Error("The original WSM backdrop is unavailable");
            if (!setImage(backdropURL)) throw Error("macOS did not restore the WSM backdrop");
        }
        if (!files.removeItemAtPathError(journal, null)) throw Error("Could not clear the wallpaper journal");
        return;
    }

    if (current !== backdrop) return;
    const builtIn = "/System/Library/CoreServices/DefaultDesktop.heic";
    if (!files.isReadableFileAtPath(builtIn)) return;
    const replacement = $.NSURL.fileURLWithPath(builtIn).URLByResolvingSymlinksInPath;
    if (!replacement.path.writeToFileAtomicallyEncodingError(journal, true, $.NSUTF8StringEncoding, null))
        throw Error("Could not save the wallpaper journal");
    if (!setImage(replacement)) {
        if (!files.removeItemAtPathError(journal, null)) throw Error("Could not clear the failed wallpaper migration");
        throw Error("macOS did not accept the default desktop image");
    }
}
JXA
}

case "$1" in
    apply)
        [ ! -e "$state/rolled-back" ] || exit 0
        if [ ! -f "$state/applied" ]; then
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
                    restart_finder
                fi
            fi
            touch "$state/applied"
        fi
        if [ ! -f "$state/v2-applied" ]; then
            if [ -f "$state/wsm-dock" ] || [ -f /Library/WSM/trim-version ]; then
                desktop_ux_v2_keys remember_and_clear
                restore_desktop_agents
                if [ -f "$state/com.apple.dock.mineffect" ] || [ -f "$state/com.apple.dock.show-recents" ]; then
                    killall Dock 2>/dev/null || true
                fi
                if [ -f "$state/com.apple.WindowManager.StandardHideWidgets" ] || \
                   [ -f "$state/com.apple.WindowManager.EnableTilingByEdgeDrag" ]; then
                    killall WindowManager 2>/dev/null || true
                fi
            fi
            touch "$state/v2-applied"
        fi
        desktop_wallpaper apply
        ;;
    rollback)
        [ -d "$state" ] && [ ! -f "$state/rolled-back" ] || exit 0
        dock_keys restore_key
        desktop_ux_v2_keys restore_key
        rollback_desktop_agents
        restore_key com.apple.finder CreateDesktop bool false
        killall Dock WindowManager 2>/dev/null || true
        restart_finder
        if [ -f "$state/wallpaper-applied" ]; then
            desktop_wallpaper rollback
        fi
        rm -f "$state/v2-applied"
        touch "$state/rolled-back"
        ;;
esac
