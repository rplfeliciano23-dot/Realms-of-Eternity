# Arte HD original — WILD FRONTIER 2D

Esta pasta contém ilustrações vetoriais originais criadas para o projeto, em estilo naturalista de aventura: contornos orgânicos, volumes em camadas, sombras pintadas e cores de floresta.

## Arquivos
- `ground_meadow.svg`: terreno de pradaria com trilha, marcas de pincel e variações de grama.
- `wild_frontier_atlas.svg`: atlas 4 × 3, com células de 256 × 256.
  - Linha 1: carvalho, pinheiro, árvore jovem e moita com frutos.
  - Linha 2: rocha, explorador, fogueira e lagoa.
  - Linha 3: toco, flores silvestres, capim e tronco caído.

## Integração
O script `scripts/world.gd` carrega os SVGs com `preload` e desenha regiões do atlas com `draw_texture_rect_region`. Os SVGs permanecem vetoriais no repositório e podem ser redimensionados no pipeline de importação do Godot.

## Desempenho e compatibilidade
A arte usa formas, caminhos, gradientes e transparência SVG simples; não depende de filtros SVG complexos, scripts externos ou pacotes binários. O terreno é uma única textura de fundo e todos os objetos compartilham um único atlas, reduzindo trocas de textura. O projeto mantém o renderizador Compatibility e a resolução-base 960 × 540 para Android.
