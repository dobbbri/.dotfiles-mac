#!/usr/bin/env bash
# Instala o ambiente Doom Emacs (MacPorts) com dotfiles via link simbólico.
# Uso: ./install.sh            instalação completa
#      ./install.sh grammars   só (re)instala as gramáticas do Tree-sitter
set -euo pipefail

DOOM_REPO="https://github.com/doomemacs/doomemacs"
EMACS_DIR="$HOME/.config/emacs"
DOOM_DIR="$HOME/.config/doom"
DOTFILES_DOOM_DIR="$HOME/.dotfiles-mac/doom-emacs/.config/doom"   # sem barra no final
EMACS_APP="/Applications/MacPorts/Emacs.app"
# Gramáticas ficam fora do Doom (sobrevivem a `doom sync' e a reinstalações).
# Deve ser o mesmo caminho usado em `treesit-extra-load-path' no config.el.
TS_DIR="${TS_DIR:-$HOME/.local/share/tree-sitter}"

create_wrapper() {
    local name="$1" target="$2" dest="/opt/local/bin/$1"
    if [ -x "$target" ] && [ ! -e "$dest" ]; then
        echo "📦 Criando wrapper de $name em $dest..."
        sudo mkdir -p /opt/local/bin
        sudo tee "$dest" > /dev/null <<EOF
#!/bin/sh
# Wrapper gerado pelo install.sh (Emacs.app do MacPorts)
exec "$target" "\$@"
EOF
        sudo chmod +x "$dest"
    fi
}

install_grammars() {
    echo "🌳 Baixando e compilando gramáticas do Tree-sitter em $TS_DIR..."

    if ! command -v emacs >/dev/null 2>&1; then
        echo "❌ 'emacs' não encontrado no PATH."
        return 1
    fi

    # O Emacs precisa ter sido compilado com suporte a Tree-sitter
    if ! emacs --batch -Q --eval \
        '(kill-emacs (if (and (fboundp (quote treesit-available-p)) (treesit-available-p)) 0 1))' \
        >/dev/null 2>&1; then
        echo "❌ Este Emacs não tem suporte a Tree-sitter."
        echo "   Instale a biblioteca (sudo port install tree-sitter) e reinstale o emacs-app."
        return 1
    fi

    # Compilar as gramáticas exige compilador C e C++ (Xcode Command Line Tools)
    for cmd in cc c++ git; do
        command -v "$cmd" >/dev/null 2>&1 || echo "⚠️  '$cmd' não encontrado: a compilação das gramáticas pode falhar (xcode-select --install)."
    done

    mkdir -p "$TS_DIR"

    local el rc=0
    el="$(mktemp -t treesit-grammars)"
    cat > "$el" <<'EL_EOF'
;;; -*- lexical-binding: t; -*-
(require 'treesit)
(require 'subr-x)

;; Verifica só a pasta de destino: o Emacs (-Q) e o Doom procuram em pastas
;; padrão diferentes, então `treesit-language-available-p' enganaria aqui.
(defun my/ts-installed-p (lang out)
  (file-expand-wildcards (expand-file-name (format "libtree-sitter-%s.*" lang) out)))

(let* ((out (expand-file-name (getenv "TS_DIR")))
       (treesit-extra-load-path (list out))
       (treesit-language-source-alist
        '((astro      "https://github.com/virchau13/tree-sitter-astro")
          (css        "https://github.com/tree-sitter/tree-sitter-css")
          (javascript "https://github.com/tree-sitter/tree-sitter-javascript" "master" "src")
          (json       "https://github.com/tree-sitter/tree-sitter-json")
          (html       "https://github.com/tree-sitter/tree-sitter-html")
          (bash       "https://github.com/tree-sitter/tree-sitter-bash")
          (yaml       "https://github.com/tree-sitter-grammars/tree-sitter-yaml")
          (markdown        "https://github.com/tree-sitter-grammars/tree-sitter-markdown" "split_parser" "tree-sitter-markdown/src")
          (markdown-inline "https://github.com/tree-sitter-grammars/tree-sitter-markdown" "split_parser" "tree-sitter-markdown-inline/src")
          (tsx        "https://github.com/tree-sitter/tree-sitter-typescript" "master" "tsx/src")
          (typescript "https://github.com/tree-sitter/tree-sitter-typescript" "master" "typescript/src")))
       (langs '(astro css javascript json html tsx typescript
                bash yaml markdown markdown-inline))
       (failed nil))
  (make-directory out t)

  ;; Instala as que ainda não estão em TS_DIR (astro: repo virchau13, revisão master,
  ;; a mesma recomendada pelo README do astro-ts-mode)
  (dolist (lang langs)
    (unless (my/ts-installed-p lang out)
      (message "Instalando gramática: %s" lang)
      (condition-case err
          (treesit-install-language-grammar lang out)
        (error (message "❌ %s: %s" lang (error-message-string err))))))

  ;; Resumo
  (dolist (lang langs)
    (if (my/ts-installed-p lang out)
        (message "✅ %s" lang)
      (push lang failed)
      (message "❌ %s não disponível" lang)))
  (kill-emacs (if failed 1 0)))
EL_EOF

    if TS_DIR="$TS_DIR" emacs --batch -Q --load "$el"; then
        echo "✅ Gramáticas do Tree-sitter prontas."
    else
        rc=1
        echo "⚠️  Algumas gramáticas falharam. Rode './install.sh grammars' para tentar de novo"
        echo "   ou use M-x treesit-install-language-grammar dentro do Emacs."
    fi
    rm -f "$el"
    return "$rc"
}

# Modo "só gramáticas"
if [ "${1:-}" = "grammars" ]; then
    install_grammars
    exit $?
fi

echo "🚀 Iniciando instalação do ambiente Doom Emacs..."

if [ ! -d "$DOTFILES_DOOM_DIR" ]; then
    echo "❌ Dotfiles do Doom não encontrados em $DOTFILES_DOOM_DIR"
    exit 1
fi

# Wrappers no PATH para o Emacs.app do MacPorts (emacs e emacsclient)
if [ -d "$EMACS_APP" ]; then
    create_wrapper emacs "$EMACS_APP/Contents/MacOS/Emacs"
    create_wrapper emacsclient "$EMACS_APP/Contents/MacOS/bin/emacsclient"
fi

for cmd in git emacs emacsclient rg fd node npm cc c++ cmake; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "⚠️  Aviso: '$cmd' não encontrado no PATH."
    fi
done

if command -v npm >/dev/null 2>&1; then
    echo "📦 Instalando servidores LSP globais (Astro, TypeScript, Tailwind, Biome)..."
    npm install -g @astrojs/language-server typescript typescript-language-server \
        @tailwindcss/language-server @biomejs/biome \
        || echo "⚠️  Falha ao instalar pacotes npm globais (verifique permissões do npm)."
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

export PATH="$EMACS_DIR/bin:$PATH"
if [ ! -d "$EMACS_DIR/.local" ]; then
    echo "⚙️  Executando doom install..."
    doom install --no-config
fi

# --env também regenera o arquivo de variáveis de ambiente (PATH do shell) do Doom
echo "🔄 Sincronizando pacotes e variáveis de ambiente (doom sync --env)..."
doom sync --env

# Gramáticas do Tree-sitter
install_grammars || echo "⚠️  Continuando sem todas as gramáticas."

echo "✅ Instalação concluída!"
echo "   Dica: para usar o daemon/emacsclient, rode scripts/emacs-daemon.sh install"
