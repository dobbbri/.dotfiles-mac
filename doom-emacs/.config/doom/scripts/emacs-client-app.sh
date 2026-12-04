#!/usr/bin/env bash
# Cria "~/Applications/Emacs Client.app": um ícone que abre um novo frame no
# daemon (emacsclient) em vez de iniciar outro Emacs.
set -euo pipefail

EMACS_APP="${EMACS_APP:-/Applications/MacPorts/Emacs.app}"
APP="$HOME/Applications/Emacs Client.app"

[[ -d "$EMACS_APP" ]] || { echo "Emacs.app não encontrado em $EMACS_APP (defina EMACS_APP=...)"; exit 1; }

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Reaproveita o ícone do Emacs.app
ICON="$(ls "$EMACS_APP"/Contents/Resources/*.icns 2>/dev/null | head -n 1 || true)"
[[ -n "$ICON" ]] && cp "$ICON" "$APP/Contents/Resources/Emacs.icns"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>Emacs Client</string>
  <key>CFBundleIdentifier</key>
  <string>org.gnu.emacsclient.launcher</string>
  <key>CFBundleExecutable</key>
  <string>EmacsClient</string>
  <key>CFBundleIconFile</key>
  <string>Emacs</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSUIElement</key>
  <true/>
</dict>
</plist>
EOF

cat > "$APP/Contents/MacOS/EmacsClient" <<EOF
#!/bin/bash
EC="$EMACS_APP/Contents/MacOS/bin/emacsclient"
[[ -x /opt/local/bin/emacsclient ]] && EC=/opt/local/bin/emacsclient
# Novo frame GUI no daemon (o daemon é iniciado pelo launchd)
"\$EC" -c -n --alternate-editor= >/dev/null 2>&1
# Traz o Emacs para frente
osascript -e 'tell application "Emacs" to activate' >/dev/null 2>&1 || true
EOF
chmod +x "$APP/Contents/MacOS/EmacsClient"

touch "$APP"
echo "Criado: $APP"
echo "Abra com: open \"$APP\"  e arraste para o Dock."
