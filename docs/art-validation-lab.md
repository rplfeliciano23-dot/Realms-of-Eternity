# Laboratório de validação visual

## Objetivo

A cena `scenes/art_validation_lab.tscn` abre os 28 PNGs diretamente do pacote original `assets/art/source/realms-art-pack.zip`. Ela permite conferir se o Godot consegue ler os arquivos, preservar transparência e exibir as proporções sem extrair, recompactar ou modificar o ZIP.

## Como executar

1. Abra o projeto no Godot 4.7.2.
2. No painel FileSystem, abra `scenes/art_validation_lab.tscn`.
3. Execute a cena atual (F6), sem alterar a cena principal do jogo.
4. Confira a contagem no rodapé. O resultado esperado é 28/28 carregados e zero falhas.

Também é possível iniciar pela linha de comando:

```bash
godot --path . scenes/art_validation_lab.tscn
```

## O que esta etapa valida

- O ZIP pode ser aberto pelo Godot.
- Os 28 arquivos esperados existem no pacote e podem ser decodificados como PNG.
- A prévia respeita a proporção original e não estica as imagens.
- A galeria não modifica os arquivos originais nem interfere na lógica das cenas jogáveis.

## O que ainda não valida

- Escala final no mundo, pivôs de personagens e ordenação Y.
- Colisões, encaixe de terrenos, repetição de texturas ou desempenho em mapas completos.
- Licença e autorização de redistribuição do pacote.
- Animação: os arquivos identificados são imagens estáticas.

## Critério para avançar

Executar a cena no Godot 4.7.2 e confirmar 28/28 PNGs carregados. Depois, criar uma segunda cena de composição com terreno, personagem, árvore, construção e recurso coletável para ajustar escala, pivôs e profundidade sem tocar no gameplay.
