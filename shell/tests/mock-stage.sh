#!/usr/bin/env bash
# Empty files for testing link selection only. No binaries are executed.
set -euo pipefail
stage=${1:?stage}
qml="$stage/usr/lib/qt6/qml/Shayar"
mkdir -p "$stage/etc/xdg/quickshell/shayar" "$stage/usr/lib/shayar" "$qml/lib"
touch "$stage/etc/xdg/quickshell/shayar/shell.qml" "$stage/usr/lib/shayar/version"
chmod +x "$stage/usr/lib/shayar/version"
touch "$qml/"{libshayar-coreplugin.so,lib/libshayar-core.so,qmldir}
for module in Blobs Components Config I18n Images Models Multimedia Services Settings Shaders State; do
    mkdir "$qml/$module"
    touch "$qml/$module/qmldir" "$qml/$module/libshayar-${module,,}plugin.so" "$qml/lib/libshayar-${module,,}.so"
done
