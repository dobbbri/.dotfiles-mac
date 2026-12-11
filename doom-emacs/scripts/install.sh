#!/usr/bin/env bash
# Instala o ambiente Doom Emacs (Emacs.app do emacsformacosx.com) com dotfiles via link simbólico.
set -euo pipefail

DOOM_REPO="https://github.com/doomemacs/doomemacs"
EMACS_DIR="$HOME/.config/emacs"
DOOM_DIR="$HOME/.config/doom"
DOTFILES_DOOM_DIR="$HOME/.dotfiles-mac/doom-emacs/doom" # sem barra no final
EMACS_APP="/Applications/Emacs.app"
EMACS_MACOS="$EMACS_APP/Contents/MacOS"
BIN_DIR="/usr/local/bin"
PORT="/opt/local/bin/port"
# Registra o que este script instalou, para o uninstall.sh remover só isso
STATE_FILE="$HOME/.local/state/dotfiles-doom-formatadores"

echo "🚀 Iniciando instalação do ambiente Doom Emacs..."

if [ ! -d "$DOTFILES_DOOM_DIR" ]; then
  echo "❌ Dotfiles do Doom não encontrados em $DOTFILES_DOOM_DIR"
  exit 1
fi

if [ ! -d "$EMACS_APP" ]; then
  echo "❌ $EMACS_APP não encontrado."
  echo "   Instale o dmg de https://emacsformacosx.com e arraste o Emacs.app para /Applications."
  exit 1
fi

# Cria/atualiza um link em /usr/local/bin. Não sobrescreve arquivos regulares que não sejam seus links.
link_emacs_bin() {
  local target="$1" link="$2"
  if [ ! -e "$target" ]; then
    echo "⚠️  $target não existe, pulando $link."
    return 0
  fi
  if [ -e "$link" ] && [ ! -L "$link" ]; then
    echo "⚠️  $link já existe e não é um link; mantido como está."
    return 0
  fi
  sudo ln -sfn "$target" "$link"
  echo "🔗 $link -> $target"
}

echo "📦 Criando links do Emacs em $BIN_DIR..."
sudo mkdir -p "$BIN_DIR"

# GUI: abre janela do macOS
link_emacs_bin "$EMACS_MACOS/Emacs" "$BIN_DIR/emacs"

# Sem daemon/emacsclient: remove link antigo do emacsclient criado por versões anteriores
if [ -L "$BIN_DIR/emacsclient" ] && readlink "$BIN_DIR/emacsclient" | grep -q "Emacs.app"; then
  sudo rm -f "$BIN_DIR/emacsclient"
  echo "🗑️  Link antigo $BIN_DIR/emacsclient removido."
fi

# Terminal: pequeno wrapper que força -nw. Um link para o script emacs-nw do app
# pode falhar (o script pode não resolver o próprio caminho), então usamos um wrapper próprio.
NW="$BIN_DIR/emacs-nw"
if [ ! -e "$NW" ] || grep -q "Emacs.app" "$NW" 2>/dev/null; then
  sudo tee "$NW" >/dev/null <<EOF
#!/bin/sh
# Wrapper gerado pelo install.sh (Emacs.app do emacsformacosx.com)
exec "$EMACS_MACOS/Emacs" -nw "\$@"
EOF
  sudo chmod +x "$NW"
  echo "📝 Wrapper criado: $NW"
else
  echo "⚠️  $NW já existe e não foi gerado por este script; mantido como está."
fi

# $BIN_DIR precisa estar no PATH desta execução (o Doom precisa de `emacs')
case ":$PATH:" in
*":$BIN_DIR:"*) ;;
*) export PATH="$BIN_DIR:$PATH" ;;
esac

# node/npm: usados pelo lsp-mode ao instalar servidores; cc/c++: compilam gramáticas;
# cmake: compila o vterm
for cmd in git emacs rg fd node npm cc c++ cmake; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "⚠️  Aviso: '$cmd' não encontrado no PATH."
  fi
done

# Garante que `emacs' resolve para o do dmg e não para um Emacs antigo (ex.: MacPorts)
resolved_emacs="$(command -v emacs || true)"
if [ "$resolved_emacs" != "$BIN_DIR/emacs" ]; then
  echo "⚠️  'emacs' resolve para $resolved_emacs (esperado: $BIN_DIR/emacs)."
  echo "   Coloque $BIN_DIR antes de /opt/local/bin no PATH (veja: which -a emacs)."
fi

# Pacotes globais do npm:
# - astro-ls: a instalação feita pelo lsp-mode falha (passo i-peers do npx)
# - prettier: formata Markdown no Apheleia (fora de projetos que o tenham)
if command -v npm >/dev/null 2>&1; then
  echo "📦 Instalando astro-ls e prettier (npm global)..."
  npm install -g typescript@6 @astrojs/language-server typescript-language-server @tailwindcss/language-server vscode-langservers-extracted @mdx-js/language-server prettier @biomejs/biome ||
    echo "⚠️  Falha ao instalar pacotes npm globais (verifique as permissões do npm)."
fi

# Formatadores usados pelo Apheleia: shfmt, stylua e taplo (MacPorts); YAML usa o prettier
mkdir -p "$(dirname "$STATE_FILE")"
touch "$STATE_FILE"
record() { grep -qxF "$1" "$STATE_FILE" || echo "$1" >>"$STATE_FILE"; }

if [ -x "$PORT" ]; then
  echo "📦 Instalando formatadores via MacPorts..."
  for p in shfmt stylua taplo; do
    if [ -n "$("$PORT" -q installed "$p")" ]; then
      echo "✅ $p já instalado."
    elif sudo "$PORT" install "$p"; then
      record "port:$p"
    else
      echo "⚠️  Falha ao instalar o port $p."
    fi
  done
else
  echo "⚠️  MacPorts não encontrado em $PORT; formatadores não instalados."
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
  echo 'export PATH="$HOME/.config/emacs/bin:$PATH"' >>"$HOME/.zshrc"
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
  $EMACS_DIR/bin/doom install --no-config
fi

# --env também regenera o arquivo de variáveis de ambiente (PATH do shell) do Doom
echo "🔄 Sincronizando pacotes e variáveis de ambiente (doom sync --env)..."
$EMACS_DIR/bin/doom sync --env

echo "✅ Instalação concluída!"
echo "   Comandos: emacs (janela gráfica), emacs-nw (no terminal)."
echo "   Gramáticas Tree-sitter: o Emacs oferece instalar ao abrir o arquivo."
echo "   Servidores LSP: astro-ls já instalado (e prettier para Markdown); os demais (tailwindcss, ts-ls) o lsp-mode oferece ao abrir o arquivo (ou M-x lsp-install-server)."
