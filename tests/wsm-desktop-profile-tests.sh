#!/bin/sh
set -eu
profile=$1
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
export HOME="$temp/home" PREFS="$temp/prefs"
mkdir -p "$HOME" "$PREFS" "$temp/bin"
cat > "$temp/bin/defaults" <<'EOF'
#!/bin/sh
case "$1" in
    read) cat "$PREFS/$2.$3" 2>/dev/null ;;
    delete) rm -f "$PREFS/$2.$3" ;;
    write) printf '%s\n' "$5" > "$PREFS/$2.$3" ;;
    *) exit 1 ;;
esac
EOF
printf '#!/bin/sh\nexit 0\n' > "$temp/bin/killall"
cat > "$temp/bin/launchctl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$PREFS/launchctl"
if [ "$1" = "print-disabled" ]; then
    if [ "${WSM_TEST_DISABLED_AGENTS:-0}" = "1" ]; then
        printf '\t"com.apple.notificationcenterui.agent" => disabled\n'
        printf '\t"com.apple.chronod" => disabled\n'
    fi
fi
EOF
chmod +x "$temp/bin/defaults" "$temp/bin/killall" "$temp/bin/launchctl"
cat > "$temp/bin/osascript" <<'EOF'
#!/bin/sh
printf '%s\n' "$4" >> "$PREFS/wallpaper-actions"
cat >/dev/null
EOF
chmod +x "$temp/bin/osascript"
export PATH="$temp/bin:$PATH"
unset SSH_CONNECTION

defaults write com.apple.dock autohide -bool 1
defaults write com.apple.dock autohide-delay -float 86400.0
defaults write com.apple.dock mineffect -string scale
defaults write com.apple.dock show-recents -bool 0
defaults write com.apple.finder CreateDesktop -bool 0
defaults write com.apple.dock magnification -bool 1
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool 0
defaults write NSGlobalDomain NSWindowResizeTime -float 0.001
defaults write com.apple.WindowManager StandardHideWidgets -bool 1
defaults write com.apple.WindowManager EnableTilingByEdgeDrag -bool 0
export WSM_TEST_DISABLED_AGENTS=1
sh "$profile" apply
test "$(cat "$PREFS/wallpaper-actions")" = apply
test ! -e "$PREFS/com.apple.dock.autohide"
test ! -e "$PREFS/com.apple.dock.autohide-delay"
test ! -e "$PREFS/com.apple.dock.mineffect"
test ! -e "$PREFS/com.apple.dock.show-recents"
test ! -e "$PREFS/com.apple.finder.CreateDesktop"
test ! -e "$PREFS/NSGlobalDomain.NSAutomaticWindowAnimationsEnabled"
test ! -e "$PREFS/NSGlobalDomain.NSWindowResizeTime"
test ! -e "$PREFS/com.apple.WindowManager.StandardHideWidgets"
test ! -e "$PREFS/com.apple.WindowManager.EnableTilingByEdgeDrag"
test "$(defaults read com.apple.dock magnification)" = 1
grep -q 'kickstart -k gui/.*com.apple.Finder' "$PREFS/launchctl"
grep -q 'enable gui/.*/com.apple.notificationcenterui.agent' "$PREFS/launchctl"
grep -q 'enable gui/.*/com.apple.chronod' "$PREFS/launchctl"

# A reconnect and the migration rollback must preserve subsequent user choices.
defaults write com.apple.dock autohide-delay -float 0.4
defaults write com.apple.WindowManager StandardHideWidgets -bool 0
sh "$profile" apply
test "$(sed -n '2p' "$PREFS/wallpaper-actions")" = apply
test "$(defaults read com.apple.dock autohide-delay)" = 0.4
test "$(defaults read com.apple.WindowManager StandardHideWidgets)" = 0
touch "$HOME/Library/Application Support/WSM Desktop/profile-v1/wallpaper-applied"
sh "$profile" rollback
test "$(sed -n '3p' "$PREFS/wallpaper-actions")" = rollback
test "$(defaults read com.apple.dock autohide)" = true
test "$(defaults read com.apple.dock autohide-delay)" = 0.4
test "$(defaults read com.apple.dock mineffect)" = scale
test "$(defaults read com.apple.WindowManager StandardHideWidgets)" = 0
test "$(defaults read com.apple.WindowManager EnableTilingByEdgeDrag)" = false
test "$(defaults read NSGlobalDomain NSAutomaticWindowAnimationsEnabled)" = false
grep -q 'disable gui/.*/com.apple.notificationcenterui.agent' "$PREFS/launchctl"
grep -q 'disable gui/.*/com.apple.chronod' "$PREFS/launchctl"

# Earlier builds may have marked applied v1 before v2 existed; upgrade to v2 cleanly.
export HOME="$temp/existing"
state="$HOME/Library/Application Support/WSM Desktop/profile-v1"
mkdir -p "$state"
touch "$state/applied" "$state/wsm-dock" "$state/wallpaper.checked"
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool 0
defaults write com.apple.WindowManager StandardHideWidgets -bool 1
printf '' > "$PREFS/wallpaper-actions"
sh "$profile" apply
test "$(cat "$PREFS/wallpaper-actions")" = apply
test "$(defaults read com.apple.dock autohide-delay)" = 0.4
test "$(defaults read com.apple.finder CreateDesktop)" = false
test ! -e "$PREFS/NSGlobalDomain.NSAutomaticWindowAnimationsEnabled"
test ! -e "$PREFS/com.apple.WindowManager.StandardHideWidgets"
sh "$profile" rollback
sh "$profile" apply
test "$(defaults read com.apple.dock autohide)" = true
test "$(defaults read com.apple.finder CreateDesktop)" = false
test "$(defaults read com.apple.WindowManager StandardHideWidgets)" = true

# A non-WSM Dock configuration survives a fresh profile.
export HOME="$temp/fresh"
mkdir -p "$HOME"
sh "$profile" apply
test "$(defaults read com.apple.dock autohide)" = true
test "$(defaults read com.apple.dock autohide-delay)" = 0.4
