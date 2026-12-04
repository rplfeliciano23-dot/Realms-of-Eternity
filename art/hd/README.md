# Arte HD original — WILD FRONTIER 2D

Esta pasta contém ilustrações vetoriais originais criadas para o projeto, em estilo naturalista de aventura: contornos orgânicos, volumes em camadas, sombras pintadas e cores de floresta.

## Arquivos
- `ground_meadow.svg`: composição de pradaria com trilha, preparada como fundo ilustrado para a cena compacta do protótipo.
- `grass_tile.svg`: textura repetível de grama para os chunks e biomas do mundo procedural.
- `wild_frontier_atlas.svg`: atlas 4 × 3 com células de 256 × 256.
  - Linha 1: carvalho, pinheiro, árvore jovem e moita com frutos.
  - Linha 2: rocha, explorador, fogueira e lagoa.
  - Linha 3: toco, flores silvestres, capim e tronco caído.

## Integração
O script `scripts/world.gd` carrega os SVGs com `preload` e desenha regiões do atlas com `draw_texture_rect_region`. O atlas é compartilhado entre árvores, arbustos, rochas, fogueiras e lagoas. A textura de grama é repetida nos chunks e recebe uma modulação discreta conforme o bioma.

## Desempenho e compatibilidade
A arte usa caminhos, formas, gradientes e transparência SVG simples; não depende de filtros SVG complexos, scripts externos ou pacotes binários. O terreno é uma textura repetida por chunk e os objetos compartilham um único atlas. O projeto mantém o renderizador Compatibility e a resolução-base 960 × 540 para Android.
