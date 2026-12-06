#!/usr/bin/env bash
# Instala o ambiente Doom Emacs (MacPorts) com dotfiles via link simbólico.
set -euo pipefail

DOOM_REPO="https://github.com/doomemacs/doomemacs"
EMACS_DIR="$HOME/.config/emacs"
DOOM_DIR="$HOME/.config/doom"
DOTFILES_DOOM_DIR="$HOME/.dotfiles-mac/doom-emacs/.config/doom"   # sem barra no final
EMACS_APP="/Applications/MacPorts/Emacs.app"

echo "🚀 Iniciando instalação do ambiente Doom Emacs..."

if [ ! -d "$DOTFILES_DOOM_DIR" ]; then
    echo "❌ Dotfiles do Doom não encontrados em $DOTFILES_DOOM_DIR"
    exit 1
fi

# Wrapper para o Emacs.app do MacPorts (o Doom precisa de `emacs' no PATH)
if [ -d "$EMACS_APP" ] && [ ! -e /opt/local/bin/emacs ]; then
    echo "📦 Criando wrapper do Emacs (MacPorts) em /opt/local/bin/emacs..."
    sudo mkdir -p /opt/local/bin
    sudo tee /opt/local/bin/emacs > /dev/null <<EOF
#!/bin/sh
# Wrapper gerado pelo install.sh (Emacs.app do MacPorts)
exec "$EMACS_APP/Contents/MacOS/Emacs" "\$@"
EOF
    sudo chmod +x /opt/local/bin/emacs
fi

# node/npm: usados pelo lsp-mode ao instalar servidores; cc/c++: compilam gramáticas;
# cmake: compila o vterm
for cmd in git emacs rg fd node npm cc c++ cmake; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "⚠️  Aviso: '$cmd' não encontrado no PATH."
    fi
done

# Pacotes globais do npm:
# - astro-ls: a instalação feita pelo lsp-mode falha (passo i-peers do npx)
# - prettier: formata Markdown no Apheleia (fora de projetos que o tenham)
if command -v npm >/dev/null 2>&1; then
    echo "📦 Instalando astro-ls e prettier (npm global)..."
    npm install -g @astrojs/language-server prettier \
        || echo "⚠️  Falha ao instalar pacotes npm globais (verifique as permissões do npm)."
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

mkdir -p "$(dirname "$DOOM_DIR")"
ln -sfn "$DOTFILES_DOOM_DIR" "$DOOM_DIR"
echo "🔗 Link simbólico: $DOOM_DIR -> $DOTFILES_DOOM_DIR"

touch "$HOME/.zshrc"
if ! grep -qF '.config/emacs/bin' "$HOME/.zshrc"; then
    echo 'export PATH="$HOME/.config/emacs/bin:$PATH"' >> "$HOME/.zshrc"
    echo "🔧 PATH atualizado no ~/.zshrc"
fi

# Só acrescenta se ainda não estiver no PATH: um PATH diferente do seu shell
# faria o `doom doctor' avisar que o arquivo de variáveis está desatualizado.
case ":$PATH:" in
    *":$EMACS_DIR/bin:"*) ;;
    *) export PATH="$EMACS_DIR/bin:$PATH" ;;
esac

if [ ! -d "$EMACS_DIR/.local" ]; then
    echo "⚙️  Executando doom install..."
    doom install --no-config
fi

# --env também regenera o arquivo de variáveis de ambiente (PATH do shell) do Doom
echo "🔄 Sincronizando pacotes e variáveis de ambiente (doom sync --env)..."
doom sync --env

echo "✅ Instalação concluída!"
echo "   Gramáticas Tree-sitter: o Emacs oferece instalar ao abrir o arquivo."
echo "   Servidores LSP: astro-ls já instalado (e prettier para Markdown); os demais (tailwindcss, ts-ls) o lsp-mode oferece ao abrir o arquivo (ou M-x lsp-install-server)."
