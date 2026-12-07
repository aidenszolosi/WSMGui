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
chmod +x "$temp/bin/defaults" "$temp/bin/killall"
export PATH="$temp/bin:$PATH"

defaults write com.apple.dock autohide -bool 1
defaults write com.apple.dock autohide-delay -float 86400.0
defaults write com.apple.finder CreateDesktop -bool 0
defaults write com.apple.dock magnification -bool 1
sh "$profile" apply
test ! -e "$PREFS/com.apple.dock.autohide"
test ! -e "$PREFS/com.apple.dock.autohide-delay"
test ! -e "$PREFS/com.apple.finder.CreateDesktop"
test "$(defaults read com.apple.dock magnification)" = 1

# A reconnect and the migration rollback must preserve subsequent user choices.
defaults write com.apple.dock autohide-delay -float 0.4
sh "$profile" apply
test "$(defaults read com.apple.dock autohide-delay)" = 0.4
sh "$profile" rollback
test "$(defaults read com.apple.dock autohide)" = true
test "$(defaults read com.apple.dock autohide-delay)" = 0.4
test "$(defaults read com.apple.finder CreateDesktop)" = false
sh "$profile" rollback
sh "$profile" apply
test "$(defaults read com.apple.dock autohide)" = true
test "$(defaults read com.apple.finder CreateDesktop)" = false

# A non-WSM Dock configuration survives a fresh profile.
export HOME="$temp/fresh"
mkdir -p "$HOME"
sh "$profile" apply
test "$(defaults read com.apple.dock autohide)" = true
test "$(defaults read com.apple.dock autohide-delay)" = 0.4
