#!/usr/bin/env bash
set -euo pipefail

EMACS_DIR="$HOME/.config/emacs"
DOOM_DIR="$HOME/.config/doom"
DAEMON_LABEL="org.gnu.emacs.daemon"
DAEMON_PLIST="$HOME/Library/LaunchAgents/$DAEMON_LABEL.plist"
CLIENT_APP="$HOME/Applications/Emacs Client.app"
TS_DIR="${TS_DIR:-$HOME/.local/share/tree-sitter}"

echo "🧹 Iniciando remoção do Doom Emacs..."

read -p "Tem certeza que deseja remover o Doom Emacs e seus caches? [s/N] " confirm
if [[ ! "$confirm" =~ ^[sS]$ ]]; then
    echo "❌ Operação cancelada."
    exit 0
fi

# 0. Parar e remover o daemon (KeepAlive o reiniciaria durante a remoção)
if [ -f "$DAEMON_PLIST" ]; then
    launchctl bootout "gui/$(id -u)/$DAEMON_LABEL" 2>/dev/null || true
    rm -f "$DAEMON_PLIST"
    echo "🗑️  Daemon do Emacs removido ($DAEMON_LABEL)."
fi

if [ -d "$CLIENT_APP" ]; then
    rm -rf "$CLIENT_APP"
    echo "🗑️  Removido $CLIENT_APP"
fi

# 1. Remover instalação do Doom (~/.config/emacs)
if [ -d "$EMACS_DIR" ]; then
    rm -rf "$EMACS_DIR"
    echo "🗑️  Removido $EMACS_DIR"
fi

# 2. Remover link ou pasta ~/.config/doom
if [ -L "$DOOM_DIR" ]; then
    rm "$DOOM_DIR"
    echo "🗑️  Link simbólico $DOOM_DIR removido."
elif [ -d "$DOOM_DIR" ]; then
    BACKUP_DIR="${DOOM_DIR}.removed.$(date +%Y%m%d%H%M%S)"
    mv "$DOOM_DIR" "$BACKUP_DIR"
    echo "💾 Pasta $DOOM_DIR movida para $BACKUP_DIR por segurança."
fi

# 3. Remover wrappers do MacPorts (opcional)
# Só remove se for um wrapper do Emacs.app (nunca o binário real do MacPorts).
for name in emacs emacsclient; do
    wrapper="/opt/local/bin/$name"
    if [ -f "$wrapper" ] && grep -q "Emacs.app" "$wrapper" 2>/dev/null; then
        read -p "Deseja remover também o wrapper $wrapper? [s/N] " rm_wrap
        if [[ "$rm_wrap" =~ ^[sS]$ ]]; then
            sudo rm -f "$wrapper"
            echo "🗑️  Wrapper $wrapper removido."
        fi
    fi
done

# 4. Gramáticas do Tree-sitter (reaproveitáveis por outras configs do Emacs)
if [ -d "$TS_DIR" ]; then
    read -p "Remover também as gramáticas do Tree-sitter em $TS_DIR? [s/N] " rm_ts
    if [[ "$rm_ts" =~ ^[sS]$ ]]; then
        rm -rf "$TS_DIR"
        echo "🗑️  Removido $TS_DIR"
    fi
fi

# 5. Limpar entrada do PATH no ~/.zshrc (guarda backup em ~/.zshrc.bak)
if [ -f "$HOME/.zshrc" ]; then
    sed -i.bak '/\.config\/emacs\/bin/d' "$HOME/.zshrc"
    echo "🔧 Entrada do Doom removida do ~/.zshrc (backup: ~/.zshrc.bak)"
fi

echo "✅ Desinstalação concluída."
