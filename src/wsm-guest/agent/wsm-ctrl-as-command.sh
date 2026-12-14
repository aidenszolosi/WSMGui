#!/bin/sh
# Opt in from the macOS desktop account when using the native Reims window.
set -eu
umask 077

fail() { printf '%s\n' "$*" >&2; exit 1; }

case ${1-} in
    enable|disable) [ "$#" -eq 1 ] || fail "Usage: sh $0 enable|disable" ;;
    *) fail "Usage: sh $0 enable|disable" ;;
esac

uid=$(/usr/bin/id -u)
domain="gui/$uid"
[ "$uid" -ne 0 ] && [ "$uid" = "$(/usr/bin/stat -f %u /dev/console)" ] &&
    /bin/launchctl print "$domain" >/dev/null 2>&1 ||
    fail 'Run this as the active macOS desktop user.'

label=com.wsmgui.ctrl-as-command
service="$domain/$label"
agents="$HOME/Library/LaunchAgents"
plist="$agents/$label.plist"

# Keep the login job self-contained so it can outlive the source checkout.
mapping_command=$(/bin/cat <<'SH'
set -eu
keyboard='{"Product":"QEMU USB Keyboard"}'
left='{"HIDKeyboardModifierMappingSrc":30064771296,"HIDKeyboardModifierMappingDst":30064771299}'
right='{"HIDKeyboardModifierMappingSrc":30064771300,"HIDKeyboardModifierMappingDst":30064771303}'
mapping=$(/usr/bin/hidutil property --matching "$keyboard" --get UserKeyMapping)
value=$(printf '%s\n' "$mapping" | /usr/bin/awk '
    $1 == "RegistryID" && $2 == "Key" && $3 == "Value" { next }
    $2 == "UserKeyMapping" { sub(/^[[:space:]]*[^[:space:]]+[[:space:]]+UserKeyMapping/, ""); devices++ }
    { gsub(/[[:space:]]/, ""); printf "%s", $0 }
    END { if (devices != 1) exit 1 }
') || { printf '%s\n' 'Expected one QEMU USB Keyboard mapping result.' >&2; exit 1; }
left_value='{HIDKeyboardModifierMappingDst=30064771299;HIDKeyboardModifierMappingSrc=30064771296;}'
right_value='{HIDKeyboardModifierMappingDst=30064771303;HIDKeyboardModifierMappingSrc=30064771300;}'
case $value in
    '(null)'|'()') state=empty ;;
    "($left_value,$right_value)"|"($right_value,$left_value)") state=ours ;;
    *) state=other ;;
esac
case "$1:$state" in
    state:*) printf '%s\n' "$state" ;;
    apply:empty) /usr/bin/hidutil property --matching "$keyboard" --set "{\"UserKeyMapping\":[$left,$right]}" ;;
    apply:ours|clear:empty|clear:other) ;;
    clear:ours) /usr/bin/hidutil property --matching "$keyboard" --set '{"UserKeyMapping":[]}' ;;
    *) printf '%s\n' 'The QEMU keyboard already has a different mapping.' >&2; exit 1 ;;
esac
SH
)

map_keyboard() { /bin/sh -c "$mapping_command" "$label" "$1"; }

if [ "$1" = disable ] && [ ! -e "$plist" ] && [ ! -L "$plist" ]; then
    if /bin/launchctl print "$service" >/dev/null 2>&1; then
        fail "The existing $label job is unmanaged."
    fi
    exit 0
fi

/bin/mkdir -p "$agents"
draft=$(/usr/bin/mktemp "$agents/.wsm-ctrl-as-command.XXXXXXXX")
trap '/bin/rm -f "$draft"' EXIT
trap 'exit 1' HUP INT TERM
{
    printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>' '<plist version="1.0"><dict>'
    printf '<key>Label</key><string>%s</string>\n' "$label"
    printf '%s\n' '<key>RunAtLoad</key><true/>' '<key>ProgramArguments</key><array>'
    printf '%s\n' '<string>/bin/sh</string><string>-c</string>' '<string>'
    printf '%s\n' "$mapping_command" | /usr/bin/sed -e 's/\&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
    printf '</string><string>%s</string><string>apply</string>\n' "$label"
    printf '%s\n' '</array></dict></plist>'
} > "$draft"
/usr/bin/plutil -lint "$draft" >/dev/null

owned_plist() { [ ! -L "$plist" ] && [ -f "$plist" ] && /usr/bin/cmp -s "$draft" "$plist"; }

legacy_plist() {
    [ ! -L "$plist" ] && [ -f "$plist" ] && /usr/bin/cmp -s "$plist" - <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.wsmgui.ctrl-as-command</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/hidutil</string>
    <string>property</string>
    <string>--matching</string>
    <string>{"Product":"QEMU USB Keyboard"}</string>
    <string>--set</string>
    <string>{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":30064771296,"HIDKeyboardModifierMappingDst":30064771299},{"HIDKeyboardModifierMappingSrc":30064771300,"HIDKeyboardModifierMappingDst":30064771303}]}</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
</dict>
</plist>
XML
}

loaded=false
if job=$(/bin/launchctl print "$service" 2>/dev/null); then
    { owned_plist || legacy_plist; } && printf '%s\n' "$job" | /usr/bin/sed 's/^[[:space:]]*//' |
        /usr/bin/grep -Fxq "path = $plist" || fail "The existing $label job is unmanaged."
    loaded=true
fi

case $1 in
    enable)
        if legacy_plist; then fail 'The earlier Ctrl-to-Command job is installed. Run disable, then enable, to update it.'; fi
        state=$(map_keyboard state)
        installed_now=false
        if [ -e "$plist" ] || [ -L "$plist" ]; then
            owned_plist || fail "An unmanaged LaunchAgent already exists at $plist."
            [ "$state" != other ] || fail 'The QEMU keyboard already has a different mapping.'
            if [ "$loaded" = false ]; then /bin/launchctl bootstrap "$domain" "$plist"; fi
        else
            [ "$state" = empty ] || fail 'The QEMU keyboard already has a mapping.'
            # Publish a complete plist, and refuse to replace an existing path.
            /bin/ln -n "$draft" "$plist"
            if ! /bin/launchctl bootstrap "$domain" "$plist"; then
                if owned_plist; then /bin/rm "$plist"; fi
                fail 'The Ctrl-to-Command LaunchAgent could not be loaded.'
            fi
            installed_now=true
        fi
        if ! map_keyboard apply >/dev/null || [ "$(map_keyboard state)" != ours ]; then
            if [ "$installed_now" = true ] && owned_plist; then
                /bin/launchctl bootout "$service"
                /bin/rm "$plist"
                map_keyboard clear >/dev/null || true
            fi
            fail 'Could not verify the Ctrl-to-Command mapping.'
        fi
        printf '%s\n' 'Ctrl-to-Command is active for the QEMU keyboard and will reapply at login.'
        ;;
    disable)
        owned_plist || legacy_plist || fail "An unmanaged LaunchAgent already exists at $plist."
        if [ "$loaded" = true ]; then /bin/launchctl bootout "$service"; fi
        map_keyboard clear >/dev/null
        /bin/rm "$plist"
        printf '%s\n' 'Removed the Ctrl-to-Command login job.'
        ;;
esac
