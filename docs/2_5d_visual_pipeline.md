# WILD FRONTIER 2D - Pipeline visual 2.5D

## Direcao aprovada
2.5D HD hand-painted: jogabilidade continua em 2D top-down. A sensacao de profundidade vem de camadas, escala, sombras, luz, paleta, oclusao e ordenacao pelo eixo Y. Nao converter o jogo para fisica ou personagem 3D.

## Base preservada
A cena principal continua sendo `res://scenes/main.tscn`, com o script funcional `res://scripts/world.gd`. Esta etapa nao altera esses arquivos nem os controles, coleta ou salvamento.

## Primeiro modulo isolado
- `scripts/visuals/handpainted_prop.gd`: prop 2D em camadas para arvore, rocha e arbusto.
- `scenes/visuals/handpainted_prop_preview.tscn`: cena de teste visual independente.
- Profundidade pelo eixo Y via z_index.
- Sombras, facetas, volumes e pinceladas desenhados por vetores.
- Sem draw_ellipse; sombras sao poligonos.
- Sem dependencias de plugins, shaders ou bibliotecas externas.

## Integracao de assets externos
Fontes candidatas verificadas:
- Kenney Foliage Pack: CC0-1.0, uso comercial permitido.
- Kenney Fantasy UI Borders: CC0-1.0, uso comercial permitido.
- Colecao Tiddybub/2d-assets: catalogo e arquivos de licenca/origem devem ser mantidos junto dos recursos.

A verificacao da licenca nao substitui a verificacao visual. Os arquivos de imagem ainda precisam ser inspecionados para confirmar se combinam com a direcao hand-painted. Nao importar um pacote inteiro automaticamente.

## Proxima integracao segura
1. Abrir a cena de preview no Godot Android.
2. Confirmar desenho, escala e profundidade.
3. Escolher sprites finais de personagem, vegetacao e rochas.
4. Converter o mundo para instancias Node2D com ordenacao Y, mantendo as posicoes de coleta e os controles atuais.
5. Integrar HUD e inventario como camada CanvasLayer separada.

## Restricoes
- Nao alterar arquivos 3D legados.
- Nao substituir o script ativo do mundo sem teste.
- Nao afirmar que o modulo foi validado no dispositivo antes do teste no Godot Android.


## Integração de arte vetorial — primeira camada

- Adicionado `art/hd/wild_frontier_atlas.svg`, com objetos vetoriais originais: carvalho, pinheiro, árvore jovem, moita, rocha, explorador ilustrado, fogueira, lagoa e detalhes de chão.
- Árvores, moitas e rochas do mundo procedural agora usam o atlas, preservando a lista de objetos e a ordenação por coordenada Y.
- Lagoas e fogueiras também usam regiões do atlas; os halos de luz da fogueira permanecem leves e desenhados por código.
- Adicionado `art/hd/grass_tile.svg`, aplicado como textura repetida com modulação de cor por bioma. A base de cor do chunk continua sendo definida pelo bioma, portanto a nova textura não transforma deserto/neve/pântano em floresta.
- A animação direcional atual do jogador e o desenho da fauna foram mantidos nesta etapa para não perder movimento e orientação. O sprite de explorador do atlas fica disponível como referência visual para a futura spritesheet direcional.
- O módulo isolado `handpainted_prop.gd` e sua cena de prévia continuam disponíveis para comparar as duas abordagens de arte.
- Esta integração precisa ser confirmada no Godot 4.7.2 e no Android; o commit não equivale a um teste visual no dispositivo.


## Direção visual mista escolhida — opção 7

A identidade visual passa a combinar:
- Base HD hand-painted com formas orgânicas e paleta natural.
- Profundidade 2.5D por sombras de contato, volumes, oclusão e ordenação Y, mantendo o mundo top-down 2D.
- Acabamento estilizado e legível em telas móveis; sem pixel art e sem converter a física para 3D.
- Textura pictórica discreta no terreno, com manchas de luz/sombra e pinceladas determinísticas por chunk.

### Primeira integração da direção mista
- O passe pictórico do chão é desenhado em cada chunk após a textura-base e antes dos detalhes/objetos.
- As posições são geradas com semente derivada das coordenadas do chunk, evitando cintilação ou mudanças entre frames.
- As cores variam por bioma (floresta, deserto/praia, neve, pântano e oceano).
- O passe usa formas e linhas leves, sem shaders, imagens extras ou conversão 3D.
- A movimentação, colisões, coleta, construção, salvamento e controles permanecem inalterados.

Esta é a primeira camada de integração da opção 7, não a substituição completa de todos os sprites. Personagens, fauna, construções e animações receberão acabamento consistente nas próximas etapas, com validação visual no Godot/Android.
