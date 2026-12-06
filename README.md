# Realms of Eternity

Reinício limpo do projeto. Esta base não reutiliza cenas, scripts, sistemas ou conteúdo da implementação anterior.

## Etapa atual: fundação de movimentação

- Movimento em oito direções por teclado (WASD/setas).
- Analógico virtual para tela sensível ao toque.
- Aceleração e desaceleração configuráveis.
- Normalização da diagonal.
- Colisão física básica com os limites da arena.
- Personagem de teste desenhado proceduralmente, sem dependência de arte final.

## Executar

Abra a pasta do projeto no Godot 4.7.2 e execute `scenes/main.tscn`.

## Controles

- WASD ou setas: mover.
- Analógico no canto inferior esquerdo: mover por toque.
- A velocidade, aceleração e atrito ficam no script `scripts/player_controller.gd`.

## Próxima validação

Testar resposta direcional, aceleração, parada, diagonal, colisão e conforto do analógico em um aparelho Android antes de adicionar animações finais ou cenários.
