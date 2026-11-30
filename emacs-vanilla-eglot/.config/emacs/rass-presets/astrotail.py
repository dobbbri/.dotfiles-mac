"""Astro: astro-ls + tailwindcss-language-server."""

import os
import shutil
from pathlib import Path
from urllib.parse import unquote, urlparse

from rassumfrassum.frassum import LspLogic, Server
from rassumfrassum.json import JSON
from rassumfrassum.util import dmerge


def _raiz(params: JSON) -> Path | None:
    """Raiz do projeto, a partir do `initialize' do cliente."""
    uri = params.get('rootUri')
    if not uri:
        pastas = params.get('workspaceFolders') or []
        uri = pastas[0].get('uri') if pastas else None
    if not uri:
        return None
    return Path(unquote(urlparse(uri).path))


def _tsdk(params: JSON) -> str | None:
    """Pasta lib do TypeScript: a do projeto, ou a global (npm) como reserva."""
    raiz = _raiz(params)
    if raiz is not None:
        local = raiz / 'node_modules' / 'typescript' / 'lib'
        if local.is_dir():
            return str(local)
    tsc = shutil.which('tsc')
    if tsc:
        # .../typescript/bin/tsc  ->  .../typescript/lib
        glob = Path(os.path.realpath(tsc)).parent.parent / 'lib'
        if glob.is_dir():
            return str(glob)
    return None


class AstroLogic(LspLogic):
    """O astro-ls precisa saber onde está o TypeScript (tsdk)."""

    async def on_client_request(
        self, method: str, params: JSON, servers: list[Server]
    ):
        if method == 'initialize':
            tsdk = _tsdk(params)
            if tsdk:
                params['initializationOptions'] = dmerge(
                    params.get('initializationOptions') or {},
                    {'typescript': {'tsdk': tsdk}},
                )
        return await super().on_client_request(method, params, servers)


def servers():
    """astro-ls e tailwindcss-language-server."""
    return [
        ['astro-ls', '--stdio'],
        ['tailwindcss-language-server', '--stdio'],
    ]


def logic_class():
    """Usa a lógica própria do Astro."""
    return AstroLogic
