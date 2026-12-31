#!/usr/bin/env bash
# Exercise the actual Hyprland global shortcuts in a disposable nested session.
set -euo pipefail
stage=$(realpath -e "${1:?supply staged install root}")
repo=$(realpath "$(dirname "$0")/../..")
weston=${WESTON_PREFIX:-/usr}
niri=${NIRI_BIN:-/usr/bin/niri}
[[ -x $niri && ( ${SHAYAR_PREVIEW:-0} == 1 || -x $weston/bin/weston ) ]] || { echo "Need Niri and Weston for headless tests" >&2; exit 1; }
# Keep the path short enough for Hyprland's Unix socket names.
if [[ ${2:-} == standalone ]]; then
    work=${SHAYAR_TEST_HOME:?use standalone.sh}
    [[ ! -x /usr/bin/caelestia && ! -f /etc/xdg/quickshell/caelestia/shell.qml &&
       ! -f /usr/lib/qt6/qml/Caelestia/qmldir && ! -x /usr/lib/caelestia/version ]]
else
    work=$(mktemp -d /tmp/sh.XXXXXX)
fi
echo "Nested test logs in $work"
cd "$work"
ulimit -c 0
mkdir -m700 -p run bin checkout
cp "$repo/shell/tests/"{mock_power,mock_player,sample}.py .
if [[ ${SHAYAR_PACKAGE_TEST:-} != 1 ]]; then
    cp -a "$repo/scripts" "$repo/config" checkout/
    ln -s "$repo/shell" checkout/shell
fi
for cmd in systemctl dbus-update-activation-environment hyprland-welcome hyprland-update-screen \
           shayar-power loginctl ddcutil awww matugen gpu-screen-recorder; do
    ln -s /usr/bin/false "bin/$cmd"
done
cat > bin/shayar-battery-profile <<'PROFILE'
#!/bin/bash
echo "$1" >> "$HOME/profiles.log"
PROFILE
cat > bin/brightnessctl <<'BACKLIGHT'
#!/bin/bash
case "$1" in
    g) echo 50 ;;
    m) echo 100 ;;
    s) echo "$2" >> "$HOME/brightness.log" ;;
    *) exit 1 ;;
esac
BACKLIGHT
chmod +x bin/shayar-battery-profile bin/brightnessctl
if [[ ${2:-} == standalone && -n ${SHAYAR_PROBE:-} ]]; then
    cat >bin/nmcli <<'NETWORK'
#!/bin/bash
if [[ $1 == monitor ]]; then
    while read -r line; do printf '%s\n' "$line"; done < "$HOME/events"
else
    echo "$*" >> "$HOME/nmcli.log"
fi
NETWORK
    cat >bin/nvidia-smi <<'GPU'
#!/bin/bash
echo "$1" >> "$HOME/gpu.log"
case "$1" in
    --query-gpu=name) echo "Fixture GPU" ;;
    --query-gpu=utilization.gpu,temperature.gpu) echo "12, 45" ;;
    *) exit 1 ;;
esac
GPU
    chmod +x bin/nmcli bin/nvidia-smi
    touch gpu.log
    mkfifo events
    mkdir -p .local/state/caelestia
    jq -n '[range(100) | {time: ((now - 7200) | todate), id: tostring, summary:"Test", appName:"Fixture"}]' > .local/state/caelestia/notifs.json
fi
mkdir -p .local/state/caelestia/wallpaper
printf '%s\n' "$stage/etc/xdg/quickshell/shayar/assets/wallpaper.webp" > .local/state/caelestia/wallpaper/path.txt
env -i HOME="$work" TMPDIR="$work" PATH="$work/bin:$work/.local/bin:/usr/bin" LANG=C.UTF-8 USER=shayar \
    SHAYAR_PACKAGE_TEST="${SHAYAR_PACKAGE_TEST:-}" SHAYAR_PROBE="${SHAYAR_PROBE:-}" SHAYAR_PREVIEW="${SHAYAR_PREVIEW:-0}" \
    SHELL=/bin/bash XDG_RUNTIME_DIR="$work/run" DBUS_SYSTEM_BUS_ADDRESS="unix:path=$work/no-system" \
    HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_TARGET=1 HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_CRASHREPORTER=1 \
    AQ_DRM_DEVICES="$work/no-device" dbus-run-session -- bash -seuo pipefail -- "$stage" "$weston" "$niri" "${2:-smoke}" <<'SESSION'
stage=$1
weston=$2
niri=$3
mode=$4
case "$mode" in smoke|standalone|hotplug|bench-idle|bench-dashboard|bench-media|bench-check|bench-media-check) ;; *) exit 2 ;; esac
pids=()
cleanup() {
    for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
    wait || true
}
trap cleanup EXIT
trap 'echo "Failed at nested session line $LINENO" >&2' ERR
wait_for() {
    for attempt in {1..100}; do
        if "$@"; then return 0; fi
        sleep .1
    done
    echo "Timed out waiting for $*" >&2
    return 1
}

# A second private bus stands in for the system bus. No host services are visible.
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$HOME/power.sock"
dbus-daemon --session --nofork --address="$DBUS_SYSTEM_BUS_ADDRESS" >bus.log 2>&1 &
pids+=("$!")
wait_for test -S power.sock
python mock_power.py >power.log 2>&1 &
pids+=("$!")
wait_for test -f power.ready

# A private graph with a null sink, no WirePlumber and no ALSA enumeration.
export PIPEWIRE_RUNTIME_DIR="$XDG_RUNTIME_DIR" PIPEWIRE_CONFIG_DIR="$HOME/pipewire"
mkdir -p pipewire/pipewire.conf.d
cp /usr/share/pipewire/{pipewire,client}.conf pipewire/
cat >pipewire/pipewire.conf.d/null.conf <<'AUDIO'
context.objects = [
    { factory = adapter args = {
        factory.name = support.null-audio-sink
        node.name = shayar-test
        media.class = Audio/Sink
        audio.position = "FL,FR"
    } }
]
AUDIO
pipewire >pipewire.log 2>&1 &
pids+=("$!")
wait_for test -S run/pipewire-0
timeout 4 pw-dump >graph.json
jq -e '[.[].info.props? | select(.["media.class"] == "Audio/Sink") | .["node.name"]] == ["shayar-test"]' graph.json >/dev/null
echo "PASS isolated PipeWire graph"

# Weston provides a headless output. Niri exposes xdg_wm_base v6 to Hyprland.
if [[ $SHAYAR_PREVIEW == 1 ]]; then
    parent_socket=host-display
else
    parent_socket=wayland-1
    map=
    for f in "$weston"/lib/{weston,libweston-*}/*.so; do map+="${f##*/}=$f;"; done
    WESTON_MODULE_MAP="$map" LD_LIBRARY_PATH="$weston/lib:$weston/lib/weston" \
        "$weston/bin/weston" --no-config -B headless --renderer=gl --shell=kiosk \
        --width=1600 --height=1000 --idle-time=0 -S wayland-1 >weston.log 2>&1 &
    pids+=("$!")
    wait_for test -S run/wayland-1
fi
touch config.kdl
WAYLAND_DISPLAY="$parent_socket" "$niri" -c "$HOME/config.kdl" -- sh -c 'echo "$WAYLAND_DISPLAY" > "$HOME/niri-display"' >niri.log 2>&1 &
niri_pid=$!
pids+=("$!")
wait_for test -s niri-display
parent=$(cat niri-display)
[[ -S run/$parent ]]
cat >hyprland.lua <<'LUA'
hl.monitor({output="",mode="preferred",position="auto",scale=1})
hl.config({misc={disable_hyprland_logo=true,disable_splash_rendering=true},xwayland={enabled=false}})
hl.on("hyprland.start",function()
    hl.exec_cmd([[printf '%s\n' "$WAYLAND_DISPLAY" "$HYPRLAND_INSTANCE_SIGNATURE" > "$HOME/nested.env"]])
end)
LUA
if [[ $SHAYAR_PREVIEW == 1 ]]; then
    cat >>hyprland.lua <<'LUA'
hl.bind("CTRL + D", hl.dsp.exec_cmd("qs -c caelestia ipc call drawers toggle dashboard"))
hl.bind("CTRL + N", hl.dsp.exec_cmd("qs -c caelestia ipc call drawers toggle sidebar"))
hl.bind("CTRL + Space", hl.dsp.exec_cmd("qs -c caelestia ipc call drawers toggle launcher"))
hl.bind("CTRL + W", hl.dsp.exec_cmd("shayar-wallpaper"))
hl.bind("CTRL + P", hl.dsp.exec_cmd("qs -c caelestia ipc call nexus displays"))
LUA
fi
WAYLAND_DISPLAY="$parent" Hyprland -c "$HOME/hyprland.lua" >hypr.log 2>&1 &
pids+=("$!")
wait_for test -s nested.env
mapfile -t nested < nested.env
export WAYLAND_DISPLAY=${nested[0]} HYPRLAND_INSTANCE_SIGNATURE=${nested[1]} QT_QPA_PLATFORM=wayland
[[ -S run/$WAYLAND_DISPLAY && -S run/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock ]]
hyprctl -j monitors >monitors.json
jq -e 'length == 1' monitors.json >/dev/null
echo "PASS private Hyprland output"

link() { bash checkout/scripts/link.sh "$@" >>link.log 2>&1; }
ipc() { timeout 3 qs -c caelestia ipc call drawers "$@"; }
ready() { ipc list 2>/dev/null | grep -qx launcher; }
no_shell() { [[ $(qs list -a -j) == "No running instances." ]]; }
if [[ $mode != standalone ]]; then link; fi
player() {
        dbus-send --session --print-reply --dest=org.mpris.MediaPlayer2.shayarfixture \
            /org/mpris/MediaPlayer2 "org.mpris.MediaPlayer2.Player.$1" >/dev/null
}
if [[ $mode == bench-* ]]; then
    if [[ $mode == bench-media* ]]; then
        python mock_player.py >player.log 2>&1 &
        pids+=("$!")
        wait_for player Play 2>>player.log
    fi
    # Alternate order across three pairs to limit effects from cache warmup.
    seconds=300
    warmup=15
    pairs=(fork overlay overlay fork fork overlay)
    if [[ $mode == bench-*-check || $mode == bench-check ]]; then
        seconds=3
        warmup=2
        pairs=(fork overlay)
    fi
    for variant in "${pairs[@]}"; do
        if [[ $variant == fork ]]; then
            link --shell-stage "$stage"
            caelestia shell >>fork.log 2>&1 &
        else
            link --shell-overlay
            qs -c caelestia -n >>overlay.log 2>&1 &
        fi
        pid=$!
        pids+=("$pid")
        sleep 1
        wait_for ready
        if [[ $variant == fork ]]; then
            grep -Fq "$stage/usr/lib/qt6/qml/Shayar/" "/proc/$pid/maps"
        else
            grep -q '/usr/lib/qt6/qml/Caelestia/' "/proc/$pid/maps"
        fi
        if [[ $mode == bench-dashboard || $mode == bench-media* ]]; then ipc toggle dashboard; fi
        sleep "$warmup"
        kill -0 "$pid"
        state=$(ipc isOpen dashboard)
        if [[ $mode == bench-dashboard || $mode == bench-media* ]]; then [[ $state == 1 ]]; else [[ $state == 0 ]]; fi
        if [[ $mode == bench-media* ]]; then
            pw-dump | jq -e 'any(.[]; .type == "PipeWire:Interface:Node" and .info.props["media.category"] == "Capture")' >/dev/null
        fi
        python sample.py --stop-on-battery --seconds "$seconds" --runs 1 "$pid" | jq -c --arg v "$variant" --arg m "$mode" \
            '. + {variant:$v, scenario:$m}' | tee -a samples.jsonl
        [[ $(ipc isOpen dashboard) == "$state" ]]
        qs -c caelestia kill --pid "$pid"
        wait "$pid" || true
        unset 'pids[-1]'
        wait_for no_shell
        sleep 1
    done
    exit 0
fi
if [[ $mode == standalone && $SHAYAR_PACKAGE_TEST == 1 ]]; then
    shayar-install >link.log
    rmdir checkout
    ln -s "$HOME/.local/share/shayar/dotfiles" checkout
elif [[ $mode == standalone ]]; then
    link --standalone "$stage"
else
    link --shell-stage "$stage"
fi
link
if [[ $mode == standalone ]]; then
    unlink bin/matugen
    # No configuration hook may contact a process outside the fixture.
    for cmd in pkill hyprctl notify-send; do ln -s /usr/bin/true "bin/$cmd"; done
    shayar-scheme set -v tonalspot
    for cmd in pkill hyprctl notify-send; do unlink "bin/$cmd"; done
    shayar scheme list | jq -e '.dynamic.wallpaper.primary and .shayar.seed.surface' >/dev/null
    [[ $(shayar-scheme get -nfv) == $'dynamic\nwallpaper\ntonalspot' ]]
    echo "PASS native palette and launcher commands without packaged Caelestia"
fi
[[ $(readlink .config/quickshell/caelestia) == "$stage/etc/xdg/quickshell/shayar" ]]
shayar shell >fork.log 2>&1 &
fork=$!
pids+=("$fork")
wait_for ready
caelestia shell -d >>fork.log 2>&1
qs list -a -j >instances.json
jq -e --argjson pid "$fork" 'length == 1 and .[0].pid == $pid' instances.json >/dev/null
if link --shell-stage "$stage"; then echo "Switched while running" >&2; exit 1; fi
echo "PASS single instance and live-switch refusal"
if [[ $SHAYAR_PREVIEW == 1 ]]; then
    notify-send -a Calendar -t 0 "Studio session" "Meeting starts at four"
    notify-send -a Messages -t 0 "A new message" "Are we still on for today?"
    ipc toggle sidebar
    echo "Preview ready. Close the Niri window to exit."
    wait "$niri_pid" || true
    exit 0
fi
if [[ $mode == standalone && -n $SHAYAR_PROBE ]]; then
    stats() { timeout 4 qs -c caelestia ipc call shayarTest stats; }
    stats >startup.json
    sleep 1
    exec 7>events
    : > nmcli.log
    printf 'network event %s\n' {1..20} >&7
    sleep 2
    stats >idle.json
    cat startup.json idle.json
    echo "Network helper calls: $(wc -l < nmcli.log)"
    if [[ $SHAYAR_PROBE == current ]]; then
        # The native defaults differ from the selected profile on both settings.
        jq -e --slurpfile config .config/caelestia/shell.json '
            .background == $config[0].background.enabled and
            .resourceInterval == $config[0].dashboard.resourceUpdateInterval
        ' startup.json >/dev/null
        echo "PASS native settings from SHAYAR_PROFILE"
        jq -e '.history == 0 and .activeAges == 0 and .expiry == 0 and (.sharedAge | not)' startup.json >/dev/null
        notify-send -t 0 'Session fixture'
        sleep .3
        jq -e '.network == 1' idle.json >/dev/null
        [[ $(wc -l < nmcli.log) == 3 ]]
        [[ $(timeout 3 qs -c caelestia ipc call shayarTest weather) == true ]]
        echo "PASS city lookup deduplication, negative result cooldown and recovery"
        ipc toggle sidebar
        sleep .5
        stats | jq -e '.sharedAge' >/dev/null
        ipc toggle sidebar
        sleep .5
        stats | jq -e '.sharedAge | not' >/dev/null
        timeout 3 notify-send -t 1500 'Expiry fixture'
        sleep .3
        stats | jq -e '.history == 2 and .expiry == 1 and .sharedAge' >/dev/null
        sleep 2
        stats | jq -e '.expiry == 0 and (.sharedAge | not)' >/dev/null
        jq -e 'length == 100 and all(.[]; has("id"))' .local/state/caelestia/notifs.json >/dev/null
        echo "PASS session-only history, sidebar lifecycle and popup expiry"
        timeout 3 qs -c caelestia ipc call shayarTest launcherCommands >launcher.json
        jq -e 'contains([["shayar-wallpaper","--random"], ["shayar","shell","nexus","open"]])' launcher.json >/dev/null
        echo "PASS native launcher defaults"
        shayar-wallpaper
        [[ $(ipc isOpen launcher) == 1 ]]
        sleep .5
        ipc toggle launcher
        [[ $(ipc isOpen launcher) == 0 ]]
        echo "PASS native wallpaper picker"
        # Use the private Wayland selection and a disposable cliphist database.
        printf 'Shayar clipboard fixture' | cliphist store
        printf '#!/usr/bin/bash\ncut -f1\n' >bin/fuzzel
        chmod +x bin/fuzzel
        timeout 4 caelestia clipboard
        [[ $(timeout 4 wl-paste --no-newline) == 'Shayar clipboard fixture' ]]
        timeout 4 caelestia clipboard --delete
        [[ -z $(cliphist list) ]]
        unlink bin/fuzzel
        echo "PASS private Wayland clipboard restore and delete"
    fi
    capture_count() {
        sleep 1
        local count
        count=$(timeout 3 pw-dump | jq '[.[] | select(.type == "PipeWire:Interface:Node" and .info.props["media.category"] == "Capture")] | length')
        echo "$1 capture nodes: $count"
        [[ $SHAYAR_PROBE != current || $count == "$2" ]]
    }
    gpu_samples() { awk '/utilization/ { n++ } END { print n+0 }' gpu.log; }
    echo "GPU samples before opening $(gpu_samples)"
    ipc toggle dashboard
    capture_count no-player 0
    echo "GPU samples after opening $(gpu_samples)"
    if [[ $SHAYAR_PROBE == current ]]; then
        tabs() { timeout 3 qs -c caelestia ipc call testTabs "$@"; }
        tested_performance=false
        tabs_to_test=(0 1 2)
        if jq -e '.dashboard.showWeather != false' .config/caelestia/shell.json >/dev/null; then
            tabs_to_test+=(3)
        fi
        for tab in "${tabs_to_test[@]}" 0; do
            tabs select "$tab"
            if [[ $tab != 2 && -z ${performance_samples:-} && $tested_performance == true ]]; then
                # A query already launched on Performance can finish during the tab switch.
                sleep .3
                performance_samples=$(gpu_samples)
            fi
            sleep 1
            panes=$(tabs panes)
            echo "Tab $tab active panes $panes GPU samples $(gpu_samples)"
            [[ $panes == "[$tab]" ]]
            if [[ $tab == 2 ]]; then
                tested_performance=true
                [[ $(gpu_samples) -ge 1 ]]
            elif [[ -n ${performance_samples:-} ]]; then
                [[ $(gpu_samples) == "$performance_samples" ]]
            else
                [[ $(gpu_samples) == 0 ]]
            fi
        done
        # Compact dashboards expose playback on the dedicated Media tab.
        tabs select 1
        sleep 1
        [[ $(tabs panes) == '[1]' ]]
    fi
    python mock_player.py >player.log 2>&1 &
    pids+=("$!")
    wait_for player Play 2>>player.log
    capture_count playing 1
    player Pause
    capture_count paused 0
    player Play
    capture_count resumed 1
    ipc toggle dashboard
    capture_count closed 0
    ipc toggle dashboard
    capture_count reopened 1
    kill "${pids[-1]}"
    wait "${pids[-1]}" || true
    unset 'pids[-1]'
    capture_count player-exit 0
    ipc toggle dashboard
    capture_count reclosed 0
    echo "GPU samples after closing $(gpu_samples)"
    if [[ $SHAYAR_PROBE == current ]]; then
        [[ $(gpu_samples) == "$performance_samples" ]]
    fi
    grep -oE 'shayarProbe (opened|closed) [a-zA-Z/]+( [0-9]+ ms)?' fork.log
    if [[ $SHAYAR_PROBE == current ]]; then
        opens=$(grep -c 'shayarProbe opened dashboard/Media$' fork.log)
        [[ $opens -ge 2 ]]
        [[ $(grep -c 'shayarProbe closed dashboard/Media ' fork.log) == $opens ]]
        if grep -Eq 'shayarProbe opened (nexus/|background/)' fork.log; then
            echo "Unexpected settings or background visualiser load" >&2
            exit 1
        fi
    fi
    exec 7>&-
    qs -c caelestia kill --pid "$fork"
    exit 0
fi
hyprctl globalshortcuts >shortcuts.txt
grep -q 'caelestia:dashboard' shortcuts.txt
grep -q 'caelestia:lock' shortcuts.txt
hyprctl eval 'hl.dispatch(hl.dsp.global("caelestia:dashboard"))'
sleep 1
[[ $(ipc isOpen dashboard) == 1 ]]
ipc toggle dashboard
[[ $(ipc isOpen dashboard) == 0 ]]
echo "PASS global shortcut, lock registration and drawer IPC"
sleep .5
for drawer in launcher utilities sidebar session osd bar; do
    echo "Checking $drawer"
    [[ $(ipc isOpen "$drawer") == 0 ]]
    ipc toggle "$drawer"
    sleep .5
    [[ $(ipc isOpen "$drawer") == 1 ]]
    ipc toggle "$drawer"
    sleep .5
    [[ $(ipc isOpen "$drawer") == 0 ]]
done
source .config/shayar/scripts/shayar-notification-handler
notify_user --app "Shayar fixture" --summary "Nested Shayar test" --message "Private notification" --time 0
sleep .5
[[ $(qs -c caelestia ipc call notifs count) == 1 ]]
[[ ! -e .local/state/caelestia/notifs.json ]]
echo "PASS notification helper and session-only history"
brightness() { timeout 3 qs -c caelestia ipc call brightness "$@"; }
[[ $(brightness getFor WAYLAND-1) == 0.5 ]]
brightness setFor WAYLAND-1 40%
wait_for grep -qx '40%' brightness.log
[[ $(brightness getFor WAYLAND-1) == 0.4 ]]
[[ $(brightness getFor MISSING) == -1 ]]
echo "PASS simulated brightness read and write"
set_battery() {
    timeout 3 dbus-send --system --print-reply --dest=org.freedesktop.UPower \
        /org/freedesktop/UPower org.shayar.Test.SetBattery "boolean:$1" >/dev/null
}
touch profiles.log
[[ ! -s profiles.log ]]
set_battery true
wait_for grep -qx -- --battery profiles.log
set_battery false
wait_for grep -qx -- --ac profiles.log
[[ $(cat profiles.log) == $'--battery\n--ac' ]]
echo "PASS simulated battery and AC transitions without duplicate login apply"
awk '/\/libshayar.*\.so/ {print substr($0,index($0,"/"))}' "/proc/$fork/maps" | sort -u > libraries.txt
awk -v root="$stage/" 'index($0,root)!=1 {bad=1} END {exit bad || !NR}' libraries.txt
echo "PASS $(wc -l <libraries.txt) staged libraries"
if grep -E 'TypeError:|ReferenceError:|Failed to load configuration|is not installed' fork.log; then exit 1; fi
hotplug() {
    local log=$1 start
    start=$(wc -l <"$log")
    hyprctl output create headless SHAYAR-TEST
    wait_for has_outputs 2
    sleep 1
    hyprctl output remove SHAYAR-TEST
    wait_for has_outputs 1
    wait_for ready
    sleep 1
    tail -n "+$((start + 1))" "$log" >"$log.hotplug"
    grep -E 'TypeError:|ReferenceError:|Unable to assign' "$log.hotplug" || true
}
has_outputs() { hyprctl -j monitors | jq -e "length == $1" >/dev/null; }
if [[ $mode == hotplug || $mode == standalone ]]; then
    for cycle in 1 2 3; do
        hotplug fork.log
        if grep -qE 'TypeError:|ReferenceError:|Unable to assign' fork.log.hotplug; then
            echo "FAIL staged monitor teardown in cycle $cycle" >&2
            exit 1
        fi
        ipc toggle dashboard
        [[ $(ipc isOpen dashboard) == 1 ]]
        ipc toggle dashboard
        [[ $(ipc isOpen dashboard) == 0 ]]
    done
    echo "PASS three display reconnects and remaining display IPC"
fi
if [[ $mode == standalone ]]; then
    # Only inside the private compositor and D-Bus namespace. No PAM input.
    [[ $(timeout 3 qs -c caelestia ipc call lock isLocked) == false ]]
    timeout 3 qs -c caelestia ipc call lock lock
    locked() { hyprctl -j locked | jq -e '.locked == true' >/dev/null; }
    wait_for locked
    sleep 1
    [[ $(timeout 3 qs -c caelestia ipc call lock isLocked) == true ]]
    if grep -E 'TypeError:|ReferenceError:|Failed to load configuration' fork.log; then exit 1; fi
    echo "PASS private Wayland lock confirmed by compositor and shell"
fi
qs -c caelestia kill --pid "$fork"
wait "$fork" || true
unset 'pids[-1]'
wait_for no_shell
if [[ $mode == standalone ]]; then
    bash checkout/scripts/unlink.sh >>link.log
    [[ ! -L .config/quickshell/caelestia && ! -e .local/bin/caelestia ]]
    echo "PASS standalone session and unlink"
    exit 0
fi
link --shell-overlay
qs -c caelestia -n >overlay.log 2>&1 &
old=$!
pids+=("$old")
sleep .6
wait_for ready
grep -q '/usr/lib/qt6/qml/Caelestia/' "/proc/$old/maps"
if grep -Fq "$stage/" "/proc/$old/maps"; then exit 1; fi
echo "PASS packaged overlay rollback"
if [[ $mode == hotplug ]]; then
    hotplug overlay.log
fi
SESSION
