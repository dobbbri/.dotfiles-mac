#!/usr/bin/env bash
# Gerencia o daemon do Emacs (MacPorts) via launchd.
# Uso: emacs-daemon.sh install | restart | stop | status | logs | uninstall
set -euo pipefail

LABEL="org.gnu.emacs.daemon"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
EMACS_BIN="${EMACS_BIN:-/Applications/MacPorts/Emacs.app/Contents/MacOS/Emacs}"
DOMAIN="gui/$(id -u)"
EMACSCLIENT="${EMACSCLIENT:-$(command -v emacsclient || echo /Applications/MacPorts/Emacs.app/Contents/MacOS/bin/emacsclient)}"
LOG="/tmp/emacs-daemon.log"

write_plist() {
  mkdir -p "$(dirname "$PLIST")"
  cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>$EMACS_BIN</string>
    <string>--fg-daemon</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PATH</key>
    <string>/opt/local/bin:/opt/local/sbin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>ProcessType</key>
  <string>Interactive</string>
  <key>StandardOutPath</key>
  <string>$LOG</string>
  <key>StandardErrorPath</key>
  <string>$LOG</string>
</dict>
</plist>
EOF
}

case "${1:-}" in
  install)
    [[ -x "$EMACS_BIN" ]] || { echo "Emacs não encontrado em $EMACS_BIN (defina EMACS_BIN=...)"; exit 1; }
    write_plist
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    launchctl bootstrap "$DOMAIN" "$PLIST"
    echo "Daemon instalado e iniciado. Teste: $EMACSCLIENT -c -n -a ''"
    ;;
  restart)
    launchctl kickstart -k "$DOMAIN/$LABEL"
    ;;
  stop)
    launchctl bootout "$DOMAIN/$LABEL"
    ;;
  status)
    launchctl print "$DOMAIN/$LABEL" | head -20
    "$EMACSCLIENT" -e '(emacs-pid)' 2>/dev/null && echo "emacsclient conectado" || echo "emacsclient sem resposta"
    ;;
  logs)
    tail -f "$LOG"
    ;;
  uninstall)
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    rm -f "$PLIST"
    echo "Daemon removido."
    ;;
  *)
    echo "Uso: $0 install | restart | stop | status | logs | uninstall"
    exit 1
    ;;
esac
