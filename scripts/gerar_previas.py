"""Gera as páginas de prévia de compartilhamento em n/<id>.html.

O WhatsApp (e redes parecidas) não roda JavaScript e ignora o que vem depois do "#",
então todo link do site mostrava a prévia geral. Cada página daqui traz título, resumo
e imagem de uma notícia nas etiquetas og:, e manda o leitor na hora para #materia/<id>.
O redirecionamento é só por JavaScript: robôs de prévia não o seguem (um meta refresh ou
canonical faria alguns deles lerem a capa e voltar à prévia geral).

Roda no GitHub Actions (.github/workflows/previas.yml) a cada 30 minutos:
  - proclamações de Tibia.com (TibiaData /news/latest): título e resumo traduzidos;
    uma vez gerada, a página não é refeita (evita traduzir de novo a cada rodada);
  - matérias da Redação publicadas (Supabase): refeitas a cada rodada e apagadas
    quando saem do ar.
Sem dependências: só a biblioteca padrão do Python.
"""
import html
import json
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

SITE = 'https://felipeballinas.github.io/folhadethais/'
# Chave pública ("publishable") do Supabase, a mesma do index.html: só lê o que está no ar.
SUPA_URL = 'https://bqbjyamoyxpccxecluec.supabase.co'
SUPA_CHAVE = 'sb_publishable__XjY8pHf1q52DShBc1MDhQ_7tYY7wZo'
IMAGEM_PADRAO = 'https://felipeballinas.github.io/folhadethais/folha-de-thais-og.jpg'
PASTA = Path(__file__).resolve().parent.parent / 'n'
ID_OK = re.compile(r'^[a-z0-9-]{1,80}$')


def baixar_json(url, cabecalhos=None):
    req = urllib.request.Request(url, headers={'User-Agent': 'FolhaDeThais-previas/1.0', **(cabecalhos or {})})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def traduzir(texto):
    if not texto.strip():
        return texto
    q = urllib.parse.urlencode({'client': 'gtx', 'sl': 'auto', 'tl': 'pt', 'dt': 't', 'q': texto})
    try:
        dados = baixar_json(f'https://translate.googleapis.com/translate_a/single?{q}')
        return ''.join(parte[0] or '' for parte in dados[0]) or texto
    except Exception:
        return texto  # sem tradução, a prévia sai no original: melhor que nenhuma


def texto_do_html(h):
    h = re.sub(r'<br\s*/?>', ' ', h or '', flags=re.I)
    h = re.sub(r'</(p|li|div|h\d)>', '. ', h, flags=re.I)
    t = html.unescape(re.sub(r'<[^>]+>', ' ', h))
    t = re.sub(r'\s+', ' ', t).replace('. .', '.').strip()
    return re.sub(r'\.\s*\.', '.', t)


def resumir(t, n=200):
    t = re.sub(r'\s+', ' ', t or '').strip()
    return t if len(t) <= n else t[: n - 1].rsplit(' ', 1)[0] + '…'


def pagina(id_, titulo, resumo, imagem):
    destino = f'{SITE}#materia/{id_}'
    e = lambda s: html.escape(s or '', quote=True)
    return f'''<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>{e(titulo)} · Folha de Thais</title>
<meta name="description" content="{e(resumo)}">
<meta property="og:type" content="article">
<meta property="og:site_name" content="Folha de Thais">
<meta property="og:title" content="{e(titulo)}">
<meta property="og:description" content="{e(resumo)}">
<meta property="og:url" content="{e(SITE + 'n/' + id_ + '.html')}">
<meta property="og:image" content="{e(imagem or IMAGEM_PADRAO)}">
<meta property="og:locale" content="pt_BR">
<meta name="twitter:card" content="summary_large_image">
<meta name="robots" content="noindex">
<script>location.replace({json.dumps(destino)});</script>
</head>
<body><p><a href="{e(destino)}">{e(titulo)}: ler na Folha de Thais</a></p></body>
</html>
'''


def gravar(id_, conteudo):
    arq = PASTA / f'{id_}.html'
    if not arq.exists() or arq.read_text(encoding='utf-8') != conteudo:
        arq.write_text(conteudo, encoding='utf-8', newline='\n')
        print('gravada', arq.name)


def proclamacoes():
    noticias = baixar_json('https://api.tibiadata.com/v5/news/latest').get('news') or []
    for item in noticias:
        id_ = f"tibia-{item.get('id')}"
        if not ID_OK.match(id_) or (PASTA / f'{id_}.html').exists():
            continue
        n = baixar_json(f"https://api.tibiadata.com/v5/news/id/{item['id']}").get('news') or {}
        bruto = n.get('content_html') or ''
        img = next((s for s in re.findall(r'src="([^"]+)"', bruto) if s.startswith('https://static.tibia.com/images/')), '')
        titulo = traduzir(n.get('title') or item.get('news') or 'Proclamação de Tibia.com')
        resumo = traduzir(resumir(texto_do_html(bruto) or n.get('content') or '', 300))
        gravar(id_, pagina(id_, titulo, resumir(resumo), img))


def materias():
    linhas = baixar_json(f'{SUPA_URL}/rest/v1/materias?select=id,titulo,resumo,imagem,corpo&status=eq.publicada',
                         {'apikey': SUPA_CHAVE, 'Authorization': f'Bearer {SUPA_CHAVE}'})
    vivas = set()
    for m in linhas:
        id_ = m.get('id') or ''
        if not ID_OK.match(id_) or id_.startswith('tibia-'):
            continue
        vivas.add(id_)
        img = m.get('imagem') if str(m.get('imagem') or '').startswith('https://') else ''
        gravar(id_, pagina(id_, m.get('titulo') or 'Folha de Thais', resumir(m.get('resumo') or texto_do_html(m.get('corpo'))), img))
    # matéria que saiu do ar perde a página de prévia (as de Tibia.com ficam)
    for arq in PASTA.glob('*.html'):
        if not arq.stem.startswith('tibia-') and arq.stem not in vivas:
            arq.unlink()
            print('apagada', arq.name)


if __name__ == '__main__':
    PASTA.mkdir(exist_ok=True)
    erros = 0
    for etapa in (proclamacoes, materias):
        try:
            etapa()
        except Exception as e:  # uma fonte fora do ar não impede a outra
            erros += 1
            print(f'falhou {etapa.__name__}: {e}', file=sys.stderr)
    sys.exit(1 if erros == 2 else 0)
