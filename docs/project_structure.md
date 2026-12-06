# Estrutura do projeto

## 1. Estrutura atual

A árvore atual é pequena e funcional, mas ainda mistura responsabilidades:

- project.godot
- scenes/
  - main.tscn
  - human_city.tscn
  - elf_refuge.tscn
- scripts/
  - autoload/game_state.gd
  - game.gd
  - human_city.gd
  - elf_refuge.gd
  - player.gd
  - npc.gd
  - gather_node.gd
  - materials.gd
  - world_clock.gd
  - world_ambient.gd
  - journal.gd
  - inventory.gd
- docs/
- realms-art-pack.zip

## 2. Estrutura-alvo proposta

A próxima organização deverá separar código por responsabilidade:

- scenes/
  - main/
  - world/
    - human_city/
    - elf_refuge/
  - ui/
- scripts/
  - autoload/
  - entities/
    - player/
    - npc/
    - resources/
  - world/
    - maps/
    - simulation/
    - events/
    - history/
  - systems/
    - persistence/
    - inventory/
    - crafting/
    - combat/
    - progression/
  - ui/
    - screens/
    - panels/
    - hud/
  - ai/
    - local/
    - online/
    - validation/
    - context/
- data/
  - races/
  - items/
  - materials/
  - npcs/
  - regions/
- assets/
  - characters/
  - environments/
  - ui/
  - audio/
  - source/
- tests/
- docs/

## 3. Regras para a migração

A estrutura-alvo não deve ser criada movendo tudo de uma vez.

Para cada grupo:
1. Identificar todos os caminhos res:// que apontam para os arquivos.
2. Mover o script e o arquivo .gd.uid correspondente.
3. Atualizar cenas, preload/load, autoload e documentação.
4. Importar o projeto no Godot.
5. Executar os smoke tests.
6. Comparar o comportamento antes/depois.
7. Só então continuar com o próximo grupo.

## 4. Ordem sugerida

1. Extrair entidades reutilizáveis: Player, NPC e GatherNode.
2. Extrair painéis: Journal e Inventory.
3. Extrair sistemas puros: Materials e WorldClock.
4. Criar controlador de mapa compartilhado para Cidade Humana e Refúgio Élfico.
5. Reduzir GameState para coordenação e compatibilidade, movendo persistência e domínios gradualmente.
6. Criar diretórios e contratos para IA quando os simuladores locais estiverem definidos.

## 5. Cuidados com assets

O arquivo realms-art-pack.zip está preservado na raiz do repositório. Antes de extrair ou integrar:
- Inspecionar conteúdo e estrutura.
- Identificar licença e atribuição.
- Verificar dimensões, formatos e resolução.
- Separar arquivos-fonte de assets importados pelo Godot.
- Não sobrescrever arte existente sem comparar.
- Registrar origem e licença em documentação.

Não importar o ZIP inteiro sem triagem. Recursos finais devem ficar em assets/ e ser referenciados por caminhos explícitos.
