---
name: escrever-materia
description: Escreve o corpo de uma matéria da Folha de Thais como redator de jornal (lide, pirâmide invertida, atribuição, serviço ao leitor) no HTML que o site aceita. Use depois de apurar os fatos.
---

# Escrever a matéria

## Estrutura (pirâmide invertida)
1. **Lide (1º parágrafo):** o fato mais importante e o que muda para o jogador. Responda o quê, quem, quando e onde em até 3 frases. Nunca comece com contexto, saudação ou "Recentemente...".
2. **Detalhes:** em ordem de importância, com intertítulos `<h3>` curtos.
3. **Serviço:** uma seção prática ("O que isso quer dizer para você", "Vale comprar antes?", "Como fazer"). É o que diferencia a Folha.
4. **Fecho:** `<blockquote>` começando com "Resumo para o aventureiro apressado:", em até 3 frases.
5. **Fonte:** último parágrafo, `<p>Fonte: <a href="..." target="_blank" rel="noopener noreferrer">...</a>.</p>`.

## Estilo
- Frases curtas, voz ativa, uma ideia por parágrafo (2 a 4 frases).
- Números em algarismo, com ponto de milhar (126.000) e unidade ("2%", "nível 580").
- Termos do jogo com o nome oficial em inglês (Tibia Coins, Webshop, Task Elite) e em **negrito** na primeira vez que importam.
- Sem adjetivo de torcida ("incrível", "absurdo") no texto da Folha. O exagero fica nas aspas de quem disse.
- Atribuição em cada afirmação que não é oficial: "segundo ele", "nas palavras do youtuber".
- Aspas só para fala literal; tradução ou paráfrase vai em discurso indireto.
- Sem travessão longo como pontuação; use vírgula, dois-pontos ou ponto.
- Tamanho: 300 a 600 palavras. Matéria curta e completa vale mais que longa.

## HTML permitido
`<p>`, `<h3>`, `<ul>`/`<li>`, `<b>`, `<i>`, `<blockquote>`, `<a href="https://..." target="_blank" rel="noopener noreferrer">`. Nada de `<h1>`/`<h2>` (o título já é h2), estilos inline, scripts ou imagens no corpo (a imagem vai no campo `imagem`).

## Revisão antes de entregar
- [ ] O lide sozinho conta a notícia?
- [ ] Todo fato está na tabela da apuração?
- [ ] Opinião e relato estão atribuídos?
- [ ] Horários em Brasília?
- [ ] Ortografia e acentos conferidos; nomes de itens iguais aos da TibiaWiki?
- [ ] Tem serviço ao leitor e o resumo do aventureiro?
- [ ] A fonte está no fim, com link?
