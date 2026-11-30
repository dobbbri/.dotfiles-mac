# Variante Eglot + rass

Cópia da config `emacs-vanilla` que troca o **lsp-mode** pelo **Eglot** (embutido no
Emacs) e o **Biome** pelo **Prettier**. A config atual não é tocada: esta variante fica
numa pasta própria e se testa com `--init-directory`.

## Como testar

```sh
cd ~/.dotfiles-mac
unzip emacs-vanilla-eglot.zip          # cria emacs-vanilla-eglot/ e este README
emacs --init-directory ~/.dotfiles-mac/emacs-vanilla-eglot/.config/emacs      # gráfico
emacs -nw --init-directory ~/.dotfiles-mac/emacs-vanilla-eglot/.config/emacs  # terminal
```

A pasta de dados (`elpa/`, `var/`, `tree-sitter/`) é a da variante, então na primeira
abertura os pacotes e as gramáticas são baixados de novo (vários minutos). Para voltar,
abra o Emacs sem `--init-directory`.

Pré-requisitos além dos da config atual: **Python 3.10+** para o rass
(macOS: `sudo port install python312`).

## O que mudou

| Antes (lsp-mode)                                  | Agora (Eglot)                                          |
|---------------------------------------------------|--------------------------------------------------------|
| `init-lsp.el` (lsp-mode, ajuste do Tailwind)      | `init-eglot.el`                                        |
| `init-biome.el` (formatar, lint, code actions)    | `init-format.el` (Prettier pelo Apheleia)              |
| Flycheck                                          | Flymake (é o que o Eglot usa)                          |
| astro-ls + Tailwind pelo próprio lsp-mode         | `rass` junta os servidores num só para o Eglot         |
| Tailwind gerenciado pelo lsp-mode                 | `@tailwindcss/language-server` do npm                  |
| `SPC c B f/o/l` (Biome)                           | `SPC c o` organiza imports; sem "corrigir tudo" nem lint |

Atalhos: `SPC c a` code action, `SPC c r` renomear, `SPC c x` erros (Flymake), `SPC c f`
formatar, `K` documentação (eldoc), `SPC t f` liga/desliga o Flymake.

## Como o rass entra

O Eglot conecta um servidor por buffer. Onde o Tailwind roda junto de outro servidor, o
Eglot inicia `rass <preset>`, que sobe os dois por trás:

| Modo                      | Preset (`rass-presets/`) | Servidores                                  |
|---------------------------|--------------------------|---------------------------------------------|
| `astro-ts-mode`           | `astrotail`              | astro-ls + Tailwind (injeta o `tsdk`)       |
| `tsx-ts-mode`, `js-ts-mode` | `tsxtail`              | typescript-language-server + Tailwind       |
| `css-ts-mode`             | `csstail`                | vscode-css-language-server + Tailwind       |
| `html-ts-mode`            | `htmltail`               | vscode-html-language-server + Tailwind      |

`typescript-ts-mode` e `json-ts-mode` usam os servidores padrão do Eglot, sem Tailwind. Os
presets são copiados para `~/.config/rassumfrassum/` pelo `init-bootstrap.el`.

O `init-bootstrap.el` também instala, na primeira abertura: os servidores npm
(astro-ls, typescript-language-server, vscode-langservers-extracted, Tailwind e Prettier),
o rass (num venv em `~/.local/share/rassumfrassum-venv`, com link em `~/.local/bin/rass`)
e as gramáticas tree-sitter. Repita com `M-x my/lsp-install-missing`.

## Prettier no Astro

A formatação só roda em projetos com `.prettierrc*` ou `prettier.config.*` na raiz. Em
cada projeto Astro:

```sh
npm i -D prettier prettier-plugin-astro@0.14.1 prettier-plugin-tailwindcss
```

`.prettierrc` (o `tailwindStylesheet` é o CSS de entrada do Tailwind v4, que não usa
`tailwind.config.*`; o caminho é relativo ao `.prettierrc`):

```json
{
  "plugins": ["prettier-plugin-astro", "prettier-plugin-tailwindcss"],
  "overrides": [{ "files": "*.astro", "options": { "parser": "astro" } }],
  "tailwindStylesheet": "./src/styles/global.css"
}
```

O plugin do Tailwind deve ser o último da lista. A versão `0.14.1` do plugin do Astro está
fixada de propósito: num teste (Prettier 3.10.1, prettier-plugin-tailwindcss 0.8.1, Tailwind
4.3.5) as classes de um `.astro` foram ordenadas com o plugin do Astro `0.14.1` e NÃO com a
`1.1.2`, a mais nova. Em `.html` a ordenação funcionou nos dois casos.

Não é preciso remover o Biome do projeto para testar: cada config usa o seu formatador (esta
variante só o Prettier; a atual só o Biome, e só em projetos com `biome.json`). O Prettier só
formata: não há lint nem "corrigir tudo". Para lint, seria preciso acrescentar o ESLint
(outro servidor no preset).

## O que não foi testado

Foi validado só o que dá para validar fora do seu Mac: a sintaxe dos módulos (Emacs 29), a
busca de servidor do Eglot com as entradas de `eglot-server-programs`, e o carregamento dos
presets e a injeção do `tsdk` pelo próprio rass. Não foi testado com os servidores reais.
Pontos a observar:

- O servidor do Tailwind do npm: se aparecer `Initialized 0 projects`, veja o buffer
  `*EGLOT ... stderr*` ou `*lsp-npm-install*`.
- O rass é recente (o próprio projeto o descreve como em fase inicial).
- O log de eventos do Eglot está desligado para ganhar velocidade. Para depurar, troque
  `eglot-events-buffer-config` em `init-eglot.el` por `'(:size 2000000 :format full)` e use
  `M-x eglot-events-buffer`.
