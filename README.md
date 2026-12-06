# Realms of Eternity

Projeto Android-first em Godot 4.7.2. Esta é uma base nova, sem reutilização de cenas, scripts ou sistemas do projeto anterior.

## Etapa atual: protótipo de movimentação

- Android em orientação horizontal, com interface dimensionada para toque.
- Movimento em oito direções por analógico virtual.
- Aceleração e desaceleração configuráveis.
- Diagonal normalizada.
- Resposta visual procedural de passos, braços, tronco, cabeça e sombra.
- Direção do personagem acompanha suavemente a mudança de movimento.
- Colisões físicas com limites e obstáculos da arena.
- Teclado WASD/setas mantido apenas como apoio para testes no editor.

## Executar

Abra a pasta no Godot 4.7.2 e execute `scenes/main.tscn`.

## Exportação Android

O preset Android gera APK de depuração ARM64. O pacote usa identificador `com.realms.ofeternity` e orientação horizontal. A assinatura de distribuição será configurada separadamente para uma futura versão de publicação.

## Critérios para aprovar a movimentação

1. Controle responsivo sem atraso perceptível.
2. Velocidade consistente em todas as oito direções.
3. Parada gradual sem deslizar demais.
4. Troca de direção sem saltos visuais.
5. Colisão sem atravessar obstáculos.
6. Analógico confortável em tela de celular.
7. Desempenho estável no Moto G54.
