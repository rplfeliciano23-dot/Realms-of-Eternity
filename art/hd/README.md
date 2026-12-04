# Arte HD original — WILD FRONTIER 2D

Recursos vetoriais originais do projeto, preparados para Godot 4.7.2 e resolução-base 960 × 540.

## Recursos
- `grass_tile.svg`: textura repetível de grama.
- `ground_meadow.svg`: composição ilustrada de pradaria.
- `wild_frontier_atlas.svg`: atlas original de árvores, arbustos, rocha, fogueira, lagoa, toco, flores, capim e tronco.
- `living_world_atlas.svg`: atlas 4 × 4 com água, margem de rio, árvores, rocha e minérios, galinha, vaca, porco, ovelha, cervo, coelho, raposa e tronco.
- `original_adventurer.svg`: protagonista vetorial original do WILD FRONTIER, sem dependência de Knight/Goblin.

## Integração
`scripts/world.gd` carrega os SVGs via `preload`. O protagonista usa `original_adventurer.svg`; animais domésticos e fauna usam células do `living_world_atlas.svg`; rios usam a textura de água do atlas. Árvores, arbustos, pedras, fogueira e elementos do terreno continuam usando o atlas HD anterior.

## Grade do living_world_atlas.svg
Cada célula mede 256 × 256 px. Coordenadas (coluna, linha):
- (0,0) água; (1,0) margem; (2,0) árvore de copa; (3,0) pinheiro.
- (0,1) rocha; (1,1) cobre; (2,1) ouro; (3,1) ferro.
- (0,2) galinha; (1,2) vaca; (2,2) porco; (3,2) ovelha.
- (0,3) cervo; (1,3) coelho; (2,3) raposa; (3,3) tronco.

## Observação técnica
Os SVGs são fontes vetoriais escaláveis. A integração atual fornece sprites estáticos com movimento de jogo; o protagonista ainda não possui uma spritesheet completa de oito direções e ciclos dedicados. Essa expansão será feita sem substituir ou quebrar os sistemas de movimento, combate e interação.
