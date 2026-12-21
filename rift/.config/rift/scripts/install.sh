#!/usr/bin/env bash
# Instala o Rift: compila (se precisar), copia os binários e registra o serviço
# que inicia no login e reinicia se travar.
#
# Uso:
#   ./install.sh            # se ~/.local/bin/rift já existe, só registra o serviço
#   ./install.sh --build    # clona em ~/rift (ou atualiza), compila e instala
#
# Depois de instalado, a pasta ~/rift pode ser apagada: o serviço usa só os binários
# de ~/.local/bin. Para trocar a pasta: RIFT_SRC_DIR=/outro/caminho ./install.sh --build
set -euo pipefail

REPO_URL="https://github.com/acsandmann/rift.git"
SRC_DIR="${RIFT_SRC_DIR:-$HOME/rift}"
BIN_DIR="$HOME/.local/bin"
CONFIG_DIR="$HOME/.config/rift"
LABEL="com.rift.wm"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/rift.log"
DOMAIN="gui/$(id -u)"

say() { printf '\n==> %s\n' "$*"; }

BUILD=0
[[ "${1:-}" == "--build" ]] && BUILD=1
[[ -x "$BIN_DIR/rift" && -x "$BIN_DIR/rift-cli" ]] || BUILD=1

# 1) Compilar e instalar os binários (só quando necessário)
if [[ $BUILD -eq 1 ]]; then
  [[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"
  if ! command -v cargo >/dev/null 2>&1; then
    echo "cargo não encontrado. Rode primeiro: ./install-rust.sh"
    exit 1
  fi

  say "Obtendo o código em $SRC_DIR"
  if [[ -d "$SRC_DIR/.git" ]]; then
    git -C "$SRC_DIR" pull --ff-only
  else
    git clone "$REPO_URL" "$SRC_DIR"
  fi

  say "Compilando (no Mac de 8 GB leva ~10 min; feche apps pesados)"
  ( cd "$SRC_DIR" && cargo build --release )

  say "Copiando binários para $BIN_DIR"
  mkdir -p "$BIN_DIR"
  cp "$SRC_DIR/target/release/rift" "$SRC_DIR/target/release/rift-cli" "$BIN_DIR/"
  chmod +x "$BIN_DIR/rift" "$BIN_DIR/rift-cli"
else
  say "Binários já existem em $BIN_DIR (pulando compilação; use --build para recompilar)"
fi

# 2) Config: só avisa se não existir (ex.: restaure com 'stow rift')
if [[ ! -e "$CONFIG_DIR/config.toml" ]]; then
  mkdir -p "$CONFIG_DIR"
  echo "Aviso: $CONFIG_DIR/config.toml não existe. Restaure o seu (stow rift) antes de usar."
fi

# 3) Serviço launchd
say "Registrando o serviço $LABEL"
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>$BIN_DIR/rift</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>PATH</key>
    <string>$BIN_DIR:/opt/local/bin:/opt/local/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <dict>
    <key>SuccessfulExit</key>
    <false/>
  </dict>
  <key>ThrottleInterval</key>
  <integer>10</integer>
  <key>ProcessType</key>
  <string>Interactive</string>
  <key>LimitLoadToSessionType</key>
  <string>Aqua</string>
  <key>StandardOutPath</key>
  <string>$LOG</string>
  <key>StandardErrorPath</key>
  <string>$LOG</string>
</dict>
</plist>
PLIST
plutil -lint "$PLIST"

launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
pkill -x rift 2>/dev/null || true
sleep 1
launchctl bootstrap "$DOMAIN" "$PLIST"
launchctl kickstart -k "$DOMAIN/$LABEL"

cat <<MSG

Rift instalado e rodando como serviço ($LABEL).
  Binários:  $BIN_DIR/rift, $BIN_DIR/rift-cli
  Config:    $CONFIG_DIR/config.toml
  Log:       $LOG

Primeira vez: libere o Accessibility para $BIN_DIR/rift
(System Settings > Privacy & Security > Accessibility; use + e ⌘⇧G para colar o caminho)
e depois rode: launchctl kickstart -k $DOMAIN/$LABEL

Remover: ./uninstall.sh
MSG
