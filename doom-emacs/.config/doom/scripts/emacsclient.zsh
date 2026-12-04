# emacsclient + daemon (adicione ao ~/.zshrc: source ~/emacsclient.zsh)
# Remove aliases antigos com o mesmo nome (zsh não permite função sobre alias).
unalias e et emacsclient erestart 2>/dev/null

# Localiza o emacsclient do MacPorts (pode estar dentro do Emacs.app).
for _ec in \
  /opt/local/bin/emacsclient \
  /Applications/MacPorts/Emacs.app/Contents/MacOS/bin/emacsclient \
  /Applications/MacPorts/EmacsMac.app/Contents/MacOS/bin/emacsclient; do
  [[ -x "$_ec" ]] && { EMACSCLIENT="$_ec"; break; }
done
unset _ec

if [[ -n "${EMACSCLIENT:-}" ]]; then
  export EMACSCLIENT
  # --alternate-editor= (vazio) inicia o daemon se ele não estiver rodando.
  e()  { "$EMACSCLIENT" -c -n --alternate-editor= "$@"; }  # novo frame GUI (não bloqueia o terminal)
  et() { "$EMACSCLIENT" -t --alternate-editor= "$@"; }     # dentro do terminal
  emacsclient() { "$EMACSCLIENT" "$@"; }
  erestart() { launchctl kickstart -k "gui/$(id -u)/org.gnu.emacs.daemon"; }  # após `doom sync'
  export EDITOR="$EMACSCLIENT -t --alternate-editor="
  export VISUAL="$EMACSCLIENT -c --alternate-editor="
else
  echo "emacsclient não encontrado (veja: find /Applications /opt/local -name emacsclient)" >&2
fi
