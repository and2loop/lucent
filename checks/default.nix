# SPDX-License-Identifier: GPL-3.0-or-later
{ pkgs, source, package, sddm, activation, full }:

let
  check = name: inputs: script:
    pkgs.runCommandLocal "lucent-${name}" { nativeBuildInputs = inputs; } (script + "\ntouch $out\n");
  qmlPath = "-I ${pkgs.qt6.qtdeclarative}/lib/qt-6/qml -I ${pkgs.quickshell}/lib/qt-6/qml";
in
{
  niri-config = check "niri-config" [ pkgs.niri ] ''
    export HOME=$TMPDIR
    for f in ${package}/share/lucent/niri/config.kdl ${package}/share/lucent/niri/animations/*.kdl ${package}/share/lucent/borders/*.kdl; do
      niri validate -c "$f" > log 2>&1 || { cat log; echo "niri rejects $f"; exit 1; }
    done
  '';

  # Fails on syntax errors and broken imports; style warnings are not fatal.
  qml-lint = check "qml-lint" [ pkgs.qt6.qtdeclarative ] ''
    for f in ${package}/share/lucent/shell/*.qml ${package}/share/lucent/effects/*.qml ${sddm}/share/sddm/themes/lucent/*.qml; do
      qmllint ${qmlPath} "$f" > log 2>&1 || { cat log; echo "qmllint failed on $f"; exit 1; }
    done
  '';

  shell-scripts = check "shell-scripts" [ pkgs.shellcheck pkgs.gnugrep ] ''
    cd ${source}
    shellcheck -x -S warning $(grep -lE '^#!.*bash' bin/* tools/* checks/* install.sh uninstall.sh) lib/common.sh
  '';

  python-syntax = check "python-syntax" [ pkgs.python3 ] ''
    for f in $(find ${source} -name '*.py') $(grep -lE '^#!.*python3' ${source}/bin/*); do
      python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' "$f"
    done
  '';

  no-hex-outside-theme = check "no-hex" [ ] ''
    if grep -nE '"#[0-9A-Fa-f]{3,8}"' ${source}/shell/*.qml ${source}/shell/effects/*.qml ${source}/sddm/*.qml | grep -v '/Theme.qml:'; then
      echo "colour literals belong in Theme.qml"; exit 1
    fi
  '';

  singleton-pragma = check "singleton-pragma" [ pkgs.gawk ] ''
    for f in $(grep -l '^pragma Singleton' ${source}/shell/*.qml); do
      awk '/^pragma Singleton/ { exit bad } /\{/ { bad = 1 }' "$f" || { echo "brace before pragma Singleton in $f"; exit 1; }
    done
  '';

  settings = check "settings" [ pkgs.python3 pkgs.niri ] ''
    HOME=$TMPDIR python3 -I ${./settings.py} ${package}/bin/lucent-config
  '';

  # Every program the scripts start, looked for with the package's own PATH only.
  declared-tools = check "declared-tools" [ pkgs.python3 pkgs.shfmt pkgs.bash ] ''
    python3 -I ${./declared-tools.py} ${source} ${package}
  '';

  upgrade-safety = check "upgrade-safety" [ pkgs.python3 pkgs.bash ] ''
    python3 -I ${./upgrade-safety.py} ${pkgs.writeText "lucent-activation" activation} \
      ${package}/bin/lucent-migrate ${package}/bin/lucent-mode
  '';

  # Installs into an empty home the way any distribution does, then uninstalls.
  portable-install = check "portable-install" (with pkgs; [ python3 niri qt6.qtshadertools gtk3 gawk kdePackages.kconfig ]) ''
    cp -r ${source} source
    chmod -R u+w source
    patchShebangs source
    python3 -I ${./portable-install.py} ${source} "$PWD/source"
  '';

  # Real pointer events on the shell's own slider, on stand-ins for the rest.
  slider-wheel = check "slider-wheel" [ pkgs.qt6.qtdeclarative ] ''
    cp ${source}/shell/{Slider,Wheel}.qml ${source}/checks/tst_slider.qml .
    for name in Label Tooltip FocusRing; do
      echo 'import QtQuick; Item { property var goal; property var isHovered; property var label; property var text
        property var kindName; property var mono; property var color; property var display; property var cornerRadius; property var slack }' > $name.qml
    done
    { echo 'pragma Singleton'; echo 'import QtQuick'; echo 'QtObject { readonly property bool night: false; function mix(a, b, n) { return a }'
      grep -oh 'Theme\.[a-zA-Z]*' Slider.qml | sort -u | sed 's/Theme\.//' | grep -vx 'mix\|night' | sed 's/.*/readonly property color &: "white"/'
      echo '}'; } > Theme.qml
    echo 'singleton Theme 1.0 Theme.qml' > qmldir
    HOME=$TMPDIR QT_QPA_PLATFORM=offscreen QT_PLUGIN_PATH=${pkgs.qt6.qtbase}/lib/qt-6/plugins \
      qmltestrunner -input tst_slider.qml -import ${pkgs.qt6.qtdeclarative}/lib/qt-6/qml
  '';

  # Colour roles from a picture, with and without Pillow, and the shell's own use of them.
  palette = check "palette" [ pkgs.python3 pkgs.qt6.qtdeclarative ] ''
    python3 -B ${source}/palette/test_extract_palette.py
    ${pkgs.python3.withPackages (ps: [ ps.pillow ])}/bin/python3 -B ${source}/palette/test_extract_palette.py
    HOME=$TMPDIR python3 -B ${./theme-colours.py} ${source} ${pkgs.qt6.qtdeclarative}
  '';

  kvantum = check "kvantum" [ pkgs.python3 pkgs.bash ] ''
    python3 -B ${source}/kvantum/test_kvantum.py
  '';

  wlogout = check "wlogout" [ pkgs.python3 ] ''
    python3 -B ${source}/wlogout/test_wlogout.py
  '';

  # A host with dolphinGlass and the wallpaper palette evaluates and is wired up.
  dolphin-glass =
    let
      home = full.home-manager.users.demo;
      dolphin = pkgs.lib.findFirst (p: pkgs.lib.hasPrefix "lucent-dolphin" p.name) (throw "Dolphin is not wrapped")
        full.environment.systemPackages;
    in
    check "dolphin-glass" [ pkgs.niri ] ''
      echo ${builtins.unsafeDiscardStringContext full.system.build.toplevel.drvPath}
      export HOME=$TMPDIR
      share=${home.programs.lucent.package}/share/lucent
      grep -q "include \"$share/kvantum/niri-dolphin.kdl\"" $share/niri/config.kdl
      niri validate -c $share/niri/config.kdl
      grep -q "^LUCENT_BIN_FILES='${dolphin}/bin/dolphin'" $share/lucent.env
      for file in dbus-1/services/org.kde.dolphin.FileManager1.service systemd/user/plasma-dolphin.service; do
        grep -q "=${dolphin}/bin/dolphin --daemon" ${dolphin}/share/$file
      done
      grep -q "exec .*/kvantum/lucent-dolphin" ${dolphin}/bin/dolphin
      ! grep -q 'niri-dolphin.kdl"$' ${package}/share/lucent/niri/config.kdl
    '';

  translations = check "translations" [ pkgs.python3 ] ''
    python3 -I ${./translations.py} ${source}/shell ${source}/sddm/Main.qml
  '';

  hygiene = check "hygiene" [ ] ''
    bash ${./hygiene.sh} ${source}
  '';
}
