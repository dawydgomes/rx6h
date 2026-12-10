# XMB

Tema para EmulationStation-fcamod inspirado na CrossMediaBar do PSP.
Feito sob medida para o RX6H (RK3326, 640x480, dArkOS).

## Instalacao

A pasta inteira vai em `/roms/themes/`. Depois, no aparelho:
**Start -> UI Settings -> Theme Set -> XMB**.

A cor do fundo fica em **Start -> UI Settings -> Cor do fundo**:
Azul PSP (padrao), Verde, Roxo, Ambar, Vermelho, Grafite.

## Como foi montado

- `art/` — 130 logos, um por sistema. Icone branco em cima, nome embaixo.
  Os glifos sao desenhados a mao (19 formas) e distribuidos entre os
  sistemas por familia: todo computador de 8 bits usa o teclado, todo
  fliperama usa o gabinete, e assim por diante. Nenhum sistema fica sem
  icone.
- `colors/` — os seis fundos e os fragmentos XML que o seletor de cor usa.
  O azul e o padrao e esta no proprio `theme.xml`; os outros cinco sao
  arquivos separados.
- `assets/selector.png` — a barra de selecao da lista, com a aresta viva
  a esquerda sumindo para a direita, como no XMB.

O fundo nao e so uma imagem bonita: ele carrega a linha divisoria
horizontal e o escurecimento do lado esquerdo. Isso foi assado no PNG de
proposito, porque elemento `extra="true"` na view `system` nao e garantido
no fcamod e a linha precisa aparecer nas duas telas.

## As duas telas de jogos

O tema abre direto na **fileira de capas** (estilo PS3/PS4): capa grande no
centro, vizinhas menores dos lados, titulo acima. Isso vem do
`defaultView="grid"` na primeira linha do `theme.xml`.

A lista de texto continua existindo (views `basic`/`detailed`/`video`) para
quem preferir. Para voltar a ela, troque `defaultView="grid"` por
`defaultView="detailed"`, ou mude **Gamelist View Style** no menu do ES.

Jogo sem capa nao fica em branco: o tile mostra o nome do arquivo. Isso
importa aqui - o GBA, por exemplo, so tem arte para 35 dos 168 jogos.

## Mexer no layout

Toda a geometria assume 640x480. Os valores que mais importam estao
marcados com `AJUSTE` dentro do `theme.xml`:

1. **Onde fica o item selecionado.** `pos.x + size.x/2` do carrossel.
   Hoje `-0.40 + 1.40/2 = 0.30`, ou seja a 30% da largura, que e onde o
   XMB poe a coluna ativa. Para o comportamento padrao do ES (selecionado
   no centro), use `<pos>0 0.175</pos>` e `<size>1 0.27</size>`.
2. **Distancia entre icones.** `size.x / maxLogoCount`. Hoje
   `1.40/7 = 0.20`, 128 px numa tela de 640.
3. **Quantas capas na fileira.** `autoLayout` do `imagegrid`. Hoje `3 1`,
   que da capas de ~180 px - o tamanho que ainda se enxerga numa tela de
   3,5". `4 1` ou `5 1` mostram mais capas, menores. O segundo numero fica
   sempre em `1`, senao vira grade em vez de fileira.

Uma nota sobre texto: em elementos `<text>` a propriedade de alinhamento e
`alignment`, **nao** `horizontalAlignment` (essa e de `<image>` e e
ignorada em texto). Foi o que deixou a contagem de jogos centralizada na
primeira versao.

## Licenca

Os icones, os fundos e o XML sao originais deste tema - use como quiser.

**A fonte nao e.** `assets/SST.ttf` e a SST, fonte proprietaria da Sony,
copiada do tema `es-theme-minimal-arkos` que ja vinha no cartao. Ela esta
aqui porque e literalmente a fonte da interface do PSP e nada mais fica
igual. Para uso pessoal, tudo bem. **Se for publicar ou distribuir este
tema, troque a SST por uma fonte livre** - a Noto Sans ja esta em
`assets/noto.ttf`: basta trocar as referencias `SST.ttf` por `noto.ttf`
no `theme.xml`.
