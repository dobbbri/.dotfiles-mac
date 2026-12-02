#!/usr/bin/env bash
set -euo pipefail

DOOM_REPO="https://github.com/doomemacs/doomemacs"
EMACS_DIR="$HOME/.config/emacs"
DOOM_DIR="$HOME/.config/doom"
DOTFILES_DOOM_DIR="$HOME/.dotfiles-mac/doom-emacs/.config/doom/"

echo "🚀 Iniciando instalação do ambiente Doom Emacs..."

if [ -d "/Applications/MacPorts/Emacs.app" ] && [ ! -f "/opt/local/bin/emacs" ]; then
    echo "📦 Criando wrapper do Emacs (MacPorts) em /opt/local/bin/emacs..."
    sudo mkdir -p /opt/local/bin
    sudo tee /opt/local/bin/emacs > /dev/null << 'WRAP_EOF'
#!/bin/sh
exec /Applications/MacPorts/Emacs.app/Contents/MacOS/Emacs "$@"
WRAP_EOF
    sudo chmod +x /opt/local/bin/emacs
fi

for cmd in git emacs rg fd node npm cc; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "⚠️  Aviso: '$cmd' não encontrado no PATH."
    fi
done

if command -v npm >/dev/null 2>&1; then
    echo "📦 Instalando servidores LSP globais (Astro, TypeScript, Tailwind, Biome)..."
    npm install -g @astrojs/language-server typescript typescript-language-server @tailwindcss/language-server @biomejs/biome
fi

if [ ! -d "$EMACS_DIR" ]; then
    echo "📥 Clonando Doom Emacs em $EMACS_DIR..."
    git clone --depth 1 "$DOOM_REPO" "$EMACS_DIR"
else
    echo "✅ Doom Emacs já está presente em $EMACS_DIR."
fi

if [ -d "$DOOM_DIR" ] && [ ! -L "$DOOM_DIR" ]; then
    BACKUP_DIR="${DOOM_DIR}.backup.$(date +%Y%m%d%H%M%S)"
    echo "💾 Fazendo backup de $DOOM_DIR para $BACKUP_DIR..."
    mv "$DOOM_DIR" "$BACKUP_DIR"
fi

if [ "$DOTFILES_DOOM_DIR" != "$DOOM_DIR" ]; then
    ln -sfn "$DOTFILES_DOOM_DIR" "$DOOM_DIR"
    echo "🔗 Link simbólico criado: $DOOM_DIR -> $DOTFILES_DOOM_DIR"
fi

if [ -f "$HOME/.zshrc" ] && ! grep -q '.config/emacs/bin' "$HOME/.zshrc"; then
    echo 'export PATH="$HOME/.config/emacs/bin:$PATH"' >> "$HOME/.zshrc"
    echo "🔧 PATH atualizado no ~/.zshrc"
fi

export PATH="$EMACS_DIR/bin:$PATH"
if [ ! -d "$EMACS_DIR/.local" ]; then
    echo "⚙️  Executando doom install..."
    doom install --no-config
fi

echo "🔄 Sincronizando pacotes (doom sync)..."
doom sync

echo "🌳 Baixando e compilando gramáticas do Tree-sitter..."
emacs --batch \
  --eval "(load-file \"$DOOM_DIR/config.el\")" \
  --eval "(require 'treesit)" \
  --eval "(dolist (lang '(astro css javascript json html tsx typescript))
            (unless (treesit-language-available-p lang)
              (message \"Instalando gramática: %s\" lang)
              (treesit-install-language-grammar lang)))"

echo "✅ Instalação concluída!"
