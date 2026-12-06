# Identidade visual — Realms of Eternity

Confirmada pelo Rubens em 2026-12-06 (secção 14 do documento de visão,
agora fechada): **desenho 2D artesanal, fantasia natural**.

## Referência aprovada (2026-12-06)

O Rubens viu a prévia-conceito da Cidade Humana e aprovou — "Gostei
desse jeito, tem que ficar assim mesmo". A prévia é a referência de
estilo de todo o pack de arte:

- Ficheiro: `workspace/realms-of-eternity/preview/media-generation-realms-previa-cidade-humana-0-a55901e5-03c6-403a-aa7e-98c4b559268d.webp`
- **Traço:** contornos de tinta detalhados (linha escura castanha/preta,
  peso visível) sobre a aquarela — não é só pintura suave, o desenho a
  tinta define as formas.
- **Paleta quente:** telhados de terracota, reboco creme, calçada
  bege-acinzentada quente, verdes sálvia nas árvores, dourados no pão,
  na palha e no fogo da forja.
- **Vista:** top-down elevado (3/4): vê-se a frente e o telhado/copa.
- **Detalhe:** densidade alta de objetos pequenos (barris, caixas, galinhas,
  carro de feno, ferraduras, alhos pendurados) — o mundo parece habitado.
- **Luz:** manhã quente, sombras suaves para o lado inferior-direito.

Todo o asset novo tem de parecer saído desta imagem: mesma paleta, mesmo
peso de linha, mesma luz e mesmo nível de detalhe. Se um asset gerado
não parecer da mesma família, regenera-se com esta prévia como
referência de estilo em vez de se enviar como está.

## Escolhas confirmadas

- **Estilo:** aquarela / livro de histórias, traço artesanal suave, cores
  quentes e suaves, detalhe elevado sem realismo.
- **Perspetiva:** a câmara do jogo é **top-down 2D** (não isométrica, apesar
  da referência inicial da visão). Toda a arte é desenhada de frente com
  um ângulo ligeiramente alto, como um RPG 2D clássico: vê-se a frente e
  um pouco do telhado/copa.
- **Luz:** vem sempre de cima-esquerda; sombras suaves para o lado
  inferior-direito. O tom de noite (azul-escuro, alpha 0,55 à meia-noite)
  fica por cima da arte — a arte tem de continuar legível debaixo dele.

## Paleta

| Uso | Cor |
|---|---|
| Relva / chão da cidade | `#5d6b4f` |
| Mata profunda (Refúgio) | `#2e4a2f` |
| Musgo / manchas de mata | `#35592f` |
| Folhagem | `#3f6b35` / `#4a7a3f` |
| Pedra / rua | `#8d8578` |
| Praça / calçada | `#a89a7d` |
| Muralha | `#5a5148` |
| Madeira / mercado | `#8a5a3a` |
| Tronco / madeira escura | `#4a3520` / `#6a4a2a` |
| Terracota (Marta) | `#c96a4a` |
| Dourado (detalhes, pergaminho) | `#d7b36a` |
| Pergaminho / texto claro | `#f2eee5` |
| Pele | `#e8c98a` |
| Ferro | `#c07a3a` |
| Cristal | `#6ac8d8` |
| Cogumelo | `#b04a3a` |

## Regras de estilo

- Traço artesanal visível, sem pixel art e sem fotorrealismo.
- Sem texto dentro das imagens (os rótulos são do jogo).
- Personagens com silhueta e cor próprias por papel: dá para reconhecer
  quem é quem só pela figura (Marta: avental e cesto; Borin: avental de
  couro e martelo; Elowen: manto e cajado; Lúthien: capuz, arco e aljava).
- Humanos e elfos distinguem-se à primeira vista (elfos: orelhas
  pontudas, porte esguio, verdes e dourados; humanos: tons terrosos).
- Fundos e texturas de chão são repetíveis (sem costura visível).
- Nada de magenta nas ilustrações (ver "Transparência").

## Transparência

A ferramenta de geração de imagem não produz canal alfa. Por isso:

1. Personagens, edifícios, árvores e nós são gerados sobre fundo
   **magenta puro `#FF00FF`**.
2. Um script (`tools/chroma_key.py`, fora do repositório do jogo) converte
   o magenta em transparência real e recorta a imagem ao conteúdo,
   guardando PNG com alfa em `assets/art/`.
3. O jogo usa esses PNGs transparentes. Se uma textura falhar ao carregar,
   o código volta ao retângulo colorido antigo (fallback) e regista o erro
   no log — o jogo nunca cai por falta de arte.

## Lista de assets (`assets/art/`)

Fonte gerada a 1600×1600 (o banner a 2352×1008, recortado para 2016×1008
panorâmico 2:1); os sprites são reduzidos para 768 px no lado maior e
os chãos para 512×512. As 5 primeiras tentativas falhadas (Borin, fonte,
memorial, tree_a, tree_b) estão guardadas em `art-src/rejected/` fora do
repositório do jogo.

### Personagens (exibição ~32×44 px, colisão cápsula 14×40)

| Ficheiro | Quem |
|---|---|
| `player_human.png` | Jogador humano |
| `player_elf.png` | Jogador elfo |
| `marta.png` | Marta, mercadora |
| `borin.png` | Borin, ferreiro |
| `elowen.png` | Elowen, anciã |
| `luthien.png` | Lúthien, arqueira |

### Chãos (texturas repetidas, 512×512 no jogo)

| Ficheiro | Uso |
|---|---|
| `ground_city.png` | Chão base da Cidade Humana |
| `ground_forest.png` | Chão base do Refúgio Élfico |
| `ground_street.png` | Ruas de pedra e praça |
| `ground_trail.png` | Trilhas de terra do Refúgio |

### Edifícios e elementos (exibição = tamanho do retângulo sólido)

| Ficheiro | Uso |
|---|---|
| `market.png` | Mercado (340×220) |
| `forge.png` | Oficina do Ferreiro (340×220) |
| `fountain.png` | Fonte da Praça (90×90) |
| `memorial.png` | Memorial dos Caídos (60×80) |
| `ancient_tree.png` | Árvore Anciã (160×160) |
| `library.png` | Biblioteca das Folhas (340×220) |
| `archery_workshop.png` | Oficina de Arcos (340×220) |
| `dwelling.png` | Moradia élfica (260×180, com variação de cor por código) |
| `house.png` | Casa humana (260×180, com variação de cor por código nas 3 casas) |
| `tree_a.png` / `tree_b.png` | Árvores decorativas (64×64 + copa) |

As 3 casas da Cidade Humana partilham `house.png` com variação de cor
por código; as 2 moradias do Refúgio partilham `dwelling.png` da mesma
forma.

### Nós de coleta (exibição ~48×48 px)

| Ficheiro | Material |
|---|---|
| `node_wood.png` | Madeira |
| `node_stone.png` | Pedra |
| `node_iron.png` | Ferro |
| `node_herbs.png` | Ervas |
| `node_mushroom.png` | Cogumelo |
| `node_crystal.png` | Cristal |

Estado esgotado: o mesmo sprite com `modulate` escuro e escala 0,7
(como já fazia o código com os retângulos).

### Ecrã de origem

| Ficheiro | Uso |
|---|---|
| `origin_banner.png` | Panorâmica cidade + floresta, fundo da tela de origem (com véu escuro para o texto se ler) |

## Etapa 1 — Floresta da Travessia e masmorra (2026-12-06)

8 assets novos, no mesmo estilo aprovado (aquarela + tinta, paleta
quente, 3/4, luz de cima-esquerda). As 3 primeiras tentativas falhadas
desta leva (tree_dense_b com o tronco cortado na base, torch com halo
rosa forte à volta da chama, ruin_pillar com uma mancha roxa de sombra
pintada na base) estão guardadas em `art-src/rejected/`, junto às 5 do
pacote anterior.

### Chãos (texturas repetidas, 512×512 no jogo)

| Ficheiro | Uso |
|---|---|
| `ground_forest_dense.png` | Chão da floresta densa da Travessia (verde escuro, musgo, vegetação rasteira) |
| `ground_road.png` | Estrada de terra batida com dois sulcos de carroça — é uma **faixa de estrada** (sulcos + erva nas margens), não um chão genérico: usa-se ao longo do traçado da estrada |
| `ground_dungeon.png` | Chão de pedra da masmorra (pedra gasta, musgo nas juntas) |

### Árvores e elementos da floresta / masmorra (sprites com transparência)

| Ficheiro | Uso | Ficheiro PNG | Exibição sugerida |
|---|---|---|---|
| `tree_dense_a.png` | Carvalho grande de floresta densa, copa fechada, musgo pendurado | 768×759 | ~110×110 px |
| `tree_dense_b.png` | Pinheiro alto e esguio, pinhas, raízes visíveis — forma bem distinta da A | 437×768 | ~74×130 px |
| `dungeon_entrance.png` | Boca de caverna em arcada de pedra em ruínas, abertura escura, fetos e raízes | 768×478 | ~200×125 px |
| `ruin_pillar.png` | Pilar de pedra partido, musgo e heras, pedra caída na base | 250×768 | ~46×140 px |
| `torch.png` | Tocha de parede acesa, suporte de ferro, chama sem brilho | 199×768 | ~21×80 px |

### Ressalvas visuais desta leva (a confirmar com os olhos do Rubens no editor)

- **Fringe rosa fino** nas pontas das agulhas de `tree_dense_b` e na
  copa de `tree_dense_a` (e nas pontas dos fetos de
  `dungeon_entrance`): artefacto do chroma-key em rebordos finos e
  rendilhados, da mesma família do halo do pacote anterior
  (`player_human`/`tree_b`/`node_crystal`). A 110–130 px de exibição
  deve ser subtil, mas está lá.
- **`ground_forest_dense`**: sem costura nas bordas, mas o motivo
  repete-se de forma visível em grelha (os cogumelos claros e as
  manchas de luz repetem-se a cada 512 px). Com árvores e objetos por
  cima deve disfarçar-se; sem eles, o padrão é óbvio.
- **`ground_road`**: os sulcos continuam bem na vertical, mas os tufos
  de erva e as pegadas repetem-se a cada 512 px ao longo da estrada.
- **`ground_dungeon`**: sem costura, mas a pedra saiu mais como
  calçada de pedras pequenas partidas do que como grandes lajes gastas.
- **`torch`**: o suporte de ferro ficou um pouco desligado da tocha
  (parece flutuar por cima dela) e o sprite é mais estreito do que o
  previsto (~21 px de largura a 80 px de altura).
- **`tree_dense_b`**: as raízes ficaram expostas e espalhadas, com um
  ar ligeiramente "desenraizado".
- **`dungeon_entrance`**: é um monte de pedra isolado (sem encosta
  atrás); o interior da caverna é quase preto.

## O que ainda falta (depois desta leva)

- Animação de caminhada (2 frames) para jogador e NPCs.
- Ícones de inventário, logótipo e ecrã de carregamento.
- Avaliação visual humana no editor — os testes headless só provam que as
  texturas carregam e as cenas correm; estilo, costuras e proporções
  precisam dos olhos do Rubens no Godot.
