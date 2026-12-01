#!/usr/bin/env bash
set -euo pipefail

EMACS_DIR="$HOME/.config/emacs"
DOOM_DIR="$HOME/.config/doom"

echo "🧹 Iniciando remoção do Doom Emacs..."

read -p "Tem certeza que deseja remover o Doom Emacs e seus caches? [s/N] " confirm
if [[ ! "$confirm" =~ ^[sS]$ ]]; then
    echo "❌ Operação cancelada."
    exit 0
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

# 3. Remover wrapper do MacPorts (opcional)
if [ -f "/opt/local/bin/emacs" ]; then
    read -p "Deseja remover também o wrapper /opt/local/bin/emacs? [s/N] " rm_wrap
    if [[ "$rm_wrap" =~ ^[sS]$ ]]; then
        sudo rm -f /opt/local/bin/emacs
        echo "🗑️  Wrapper /opt/local/bin/emacs removido."
    fi
fi

# 4. Limpar entrada do PATH no ~/.zshrc
if [ -f "$HOME/.zshrc" ]; then
    sed -i '' '/\.config\/emacs\/bin/d' "$HOME/.zshrc"
    echo "🔧 Entrada do Doom removida do ~/.zshrc"
fi

echo "✅ Desinstalação concluída."
