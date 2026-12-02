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
