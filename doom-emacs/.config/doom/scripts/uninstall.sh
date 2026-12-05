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

# 4b. Dados do Doom fora de ~/.config/emacs (perfis, sessões, estado)
for d in "$HOME/.local/share/doom" "$HOME/.local/state/doom"; do
    if [ -d "$d" ]; then
        read -p "Remover também os dados do Doom em $d? [s/N] " rm_data
        if [[ "$rm_data" =~ ^[sS]$ ]]; then
            rm -rf "$d"
            echo "🗑️  Removido $d"
        fi
    fi
done

# 5. Limpar entrada do PATH no ~/.zshrc
# Se o .zshrc for um link (dotfiles/Stow), não altera: o sed -i do macOS recusa links
# e editar o arquivo de origem mexeria no repositório de dotfiles.
if [ -L "$HOME/.zshrc" ]; then
    echo "ℹ️  ~/.zshrc é um link para os dotfiles; mantido como está."
    echo "   Se o PATH do Doom estiver nele, o install.sh não o duplica."
elif [ -f "$HOME/.zshrc" ]; then
    # Remove só a linha exata criada pelo install.sh (entradas suas em listas de PATH ficam)
    cp "$HOME/.zshrc" "$HOME/.zshrc.bak"
    grep -vxF 'export PATH="$HOME/.config/emacs/bin:$PATH"' "$HOME/.zshrc.bak" > "$HOME/.zshrc" || true
    echo "🔧 Linha do PATH do Doom removida do ~/.zshrc, se existia (backup: ~/.zshrc.bak)"
fi

echo "✅ Desinstalação concluída."
