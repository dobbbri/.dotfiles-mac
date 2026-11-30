"""CSS: vscode-css-language-server + tailwindcss-language-server."""


def servers():
    """vscode-css-language-server e tailwindcss-language-server."""
    return [
        ['vscode-css-language-server', '--stdio'],
        ['tailwindcss-language-server', '--stdio'],
    ]
