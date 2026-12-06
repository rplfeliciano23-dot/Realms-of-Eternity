# Plano de integração das artes no Godot

## Estado atual confirmado

O pacote de referência foi inventariado e agora possui uma cena isolada de validação que carrega os 28 PNGs diretamente do ZIP. Os PNGs ainda não foram integrados às cenas de gameplay. A inspeção do código da branch `main` encontrou visuais provisórios construídos com `ColorRect` em:

- `scripts/player.gd`: corpo e cabeça do personagem são formas retangulares.
- `scripts/human_city.gd`: elementos visuais e marcadores são construídos programaticamente com `ColorRect`.
- `scripts/elf_refuge.gd`: elementos visuais e marcadores também usam `ColorRect`.
- `scripts/gather_node.gd`: nós de coleta usam formas provisórias.

Portanto, o pacote ainda não altera a aparência do jogo executável. Este documento é o mapa de trabalho para fazer essa transição sem substituir a lógica de movimento, interação, colisão ou coleta.

## Mapeamento inicial de assets

### Personagens

| Uso | Asset |
|---|---|
| Protagonista humano | `player_human.png` |
| Protagonista elfo | `player_elf.png` |
| NPC anão / personagem robusto | `borin.png` |
| NPCs e personagens de referência | `elowen.png`, `luthien.png`, `marta.png` |

Os nomes e aparências não devem ser usados para alterar a raça ou o papel de um NPC sem conferir a definição narrativa existente. `borin.png`, por exemplo, é apenas um recurso visual nomeado no pacote; a associação final deve respeitar a ficha do personagem no jogo.

### Cidade humana

- `house.png`: casas e edifícios residenciais.
- `forge.png`: forja/ferreiro.
- `market.png`: mercado.
- `archery_workshop.png`: oficina de arco.
- `fountain.png`: fonte ou praça.
- `memorial.png`: memorial.
- `ground_city.png`, `ground_street.png`, `ground_trail.png`: superfícies de cidade, rua e trilha.

### Refúgio élfico

- `dwelling.png`: moradia integrada à árvore.
- `library.png`: biblioteca.
- `ancient_tree.png`: árvore ancestral / marco central.
- `tree_a.png` e `tree_b.png`: vegetação.
- `ground_forest.png`: superfície de floresta.

### Recursos e coleta

- `node_wood.png`: madeira.
- `node_stone.png`: pedra.
- `node_iron.png`: minério de ferro.
- `node_crystal.png`: cristal.
- `node_herbs.png`: ervas.
- `node_mushroom.png`: cogumelos.

### Tela de origem

- `origin_banner.png`: arte de fundo ou destaque na seleção de origem. Não deve ser usada como textura de terreno.

## Regras técnicas de integração

1. Preservar os PNGs originais e usar cópias derivadas somente quando houver necessidade técnica comprovada.
2. Manter transparência dos 24 arquivos RGBA; não converter para JPEG.
3. Usar `Sprite2D` ou nós de textura apropriados para elementos individuais, com escala explícita e filtro coerente.
4. Definir pivôs/origens de personagens e objetos para que os pés ou a base do objeto determinem a posição no mundo.
5. Separar arte visual de colisão: colisões devem ser formas simples e legíveis, não o contorno detalhado da ilustração.
6. Configurar ordenação Y para personagens, NPCs, árvores e construções quando necessário, sem depender da ordem em que os nós foram criados.
7. Não presumir que as quatro texturas de terreno são seamless; verificar bordas e repetição em uma cena de teste.
8. Não presumir animações: os 28 arquivos são imagens estáticas. O movimento do personagem exige sprites/quadros adicionais ou uma solução de animação compatível, a ser planejada separadamente.
9. Manter as interações e a lógica atual durante a troca dos elementos visuais; fazer a integração por categoria, com testes após cada etapa.
10. Não remover os visuais provisórios até que o novo asset esteja posicionado, escalado e validado na cena correspondente.

## Sequência recomendada

1. **Galeria de validação:** concluída. A cena `scenes/art_validation_lab.tscn` abriu os 28 PNGs diretamente do ZIP no Godot 4.7.2 em execução headless via GitHub Actions. Isso confirma leitura/decodificação, mas não valida escala final no mundo, pivôs, tiles ou colisões.
2. **Cena de composição:** criada em `scenes/art_composition_lab.tscn`. Combina uma amostra de terreno urbano, personagem humano, árvore, casa e recurso de madeira, além de exibir as quatro texturas de terreno. A cena usa pivôs inferiores experimentais e ordenação Y em um nó separado. O GitHub Actions executou a cena com Godot 4.7.2 em modo headless com sucesso. Isso valida carregamento e execução da composição, mas ainda exige inspeção visual humana no editor/jogo para aprovar escala, contato com o chão e profundidade.
3. **Terrenos:** testar as quatro texturas em repetição e definir tiles/escala de mundo.
4. **Personagens:** substituir os retângulos do protagonista por sprites sem alterar movimento ou colisão.
5. **Recursos:** substituir os nós provisórios por sprites mantendo coleta, alcance e regeneração.
6. **NPCs:** aplicar retratos/sprites aos NPCs corretos e ajustar escala/posicionamento.
7. **Construções e vegetação:** compor a cidade humana e o refúgio élfico com camadas e colisões próprias.
8. **Interface:** avaliar o banner de origem e só depois definir ícones e elementos adicionais de UI.

## Critérios de conclusão

- As cenas mantêm movimento, interação, coleta, diálogos e salvamento.
- Os sprites não ficam esticados, cortados ou borrados de forma inesperada.
- Personagens e objetos respeitam escala visual e ordenação de profundidade.
- As texturas de terreno não exibem emendas visíveis ou repetição excessivamente óbvia.
- O jogo mantém desempenho aceitável e nenhuma referência de recurso fica quebrada.
- A direção visual permanece consistente com `docs/art-direction.md`.

## Pendências antes da integração completa

- Confirmar licença/termos de uso do pacote.
- Revisar visualmente `scenes/art_composition_lab.tscn` em janela no Godot 4.7.2; o teste headless não substitui essa revisão.
- Definir a escala-base do mundo e a resolução de referência.
- Definir como serão fornecidas as animações de caminhada/ação, pois o pacote atual não contém spritesheets.
