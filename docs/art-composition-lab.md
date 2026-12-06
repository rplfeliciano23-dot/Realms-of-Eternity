# Laboratório de composição visual

## Objetivo

A cena `scenes/art_composition_lab.tscn` combina um recorte de terreno urbano, protagonista humano, árvore, casa e recurso de madeira. Ela também mostra as quatro texturas de terreno em amostras separadas.

A cena é deliberadamente isolada. Não instancia `human_city.tscn`, `elf_refuge.tscn`, jogador, NPCs, inventário, coleta ou qualquer sistema de save.

## Como executar

No Godot 4.7.2, abra `scenes/art_composition_lab.tscn` e execute a cena atual (F6). Também pode executar:

```bash
godot --path . scenes/art_composition_lab.tscn
```

## O que a composição verifica

- Carregamento dos PNGs originais diretamente do ZIP.
- Preservação da proporção das imagens.
- Leitura visual relativa entre terreno, casa, árvore, personagem e recurso.
- Âncora inferior dos elementos verticais, simulando contato dos pés/base com o chão.
- Ordenação Y habilitada no grupo experimental.
- Comparação inicial das quatro texturas de terreno.

## Limites desta versão

- As escalas são valores iniciais de estudo, não a escala final do mundo.
- A amostra de terreno é uma única imagem 512×512, sem repetição automática. Não declara que as texturas são seamless.
- A linha horizontal é uma referência visual, não uma colisão.
- A cena não contém animações, colisões ou interações.
- A prévia headless valida abertura/carregamento dos recursos, não substitui revisão visual humana no editor/jogo.

## Critérios antes da integração

1. Revisar a cena em janela, não apenas no modo headless.
2. Confirmar que os pés do personagem e as bases dos objetos assentam corretamente.
3. Ajustar escalas relativas sem esticar texturas.
4. Conferir a ordenação quando o personagem passa à frente e atrás da árvore.
5. Avaliar as texturas de terreno em repetição antes de criar um tileset.
6. Só então propor uma primeira substituição visual em branch separada, mantendo fallback e testes de gameplay.
