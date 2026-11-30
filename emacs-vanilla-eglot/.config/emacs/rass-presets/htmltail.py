"""HTML: vscode-html-language-server + tailwindcss-language-server."""


def servers():
    """vscode-html-language-server e tailwindcss-language-server."""
    return [
        ['vscode-html-language-server', '--stdio'],
        ['tailwindcss-language-server', '--stdio'],
    ]
