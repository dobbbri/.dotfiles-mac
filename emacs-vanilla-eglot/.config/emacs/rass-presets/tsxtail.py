"""JS/TS com JSX: typescript-language-server + tailwindcss-language-server."""


def servers():
    """typescript-language-server e tailwindcss-language-server."""
    return [
        ['typescript-language-server', '--stdio'],
        ['tailwindcss-language-server', '--stdio'],
    ]
