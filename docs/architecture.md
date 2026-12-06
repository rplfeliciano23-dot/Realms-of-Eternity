# Arquitetura do projeto

## 1. Plataforma e configuração

- Engine: Godot 4.7.2.
- Linguagem: GDScript.
- Gênero/plataforma inicial: RPG 2D para PC.
- Renderer: GL Compatibility.
- Cena principal: res://scenes/main.tscn.
- Autoload atual: GameState, em scripts/autoload/game_state.gd.

## 2. Arquitetura implementada atualmente

### Estado global e persistência

GameState concentra atualmente:
- Criação e dados do personagem ativo.
- Raças e atributos iniciais.
- Registro de visitas, feitos e eventos.
- Arquivamento de personagens falecidos.
- Memória de conversas com NPCs.
- Homenagens, luto e memórias de legados.
- Inventário e estado dos nós de coleta.
- Dia, hora, clima e eventos locais.
- Leitura e gravação de user://world_state.json.

**Ponto de atenção:** o autoload cresceu e concentra responsabilidades demais. A separação em serviços menores deve acontecer gradualmente, mantendo uma API de compatibilidade para não quebrar os mapas nem os saves.

### Cenas e mapas

- scenes/main.tscn carrega a interface inicial de scripts/game.gd.
- scenes/human_city.tscn utiliza scripts/human_city.gd.
- scenes/elf_refuge.tscn utiliza scripts/elf_refuge.gd.

Os dois mapas são construídos por código. Os scripts de mapa também concentram criação de HUD, interações, seleção de alvos, diálogos e abertura dos painéis.

**Ponto de atenção:** os scripts dos mapas têm responsabilidades duplicadas. A refatoração futura deve extrair um controlador compartilhado e manter os dados específicos de cada mapa separados.

### Entidades e sistemas

- scripts/player.gd: movimento do jogador e configuração de entradas.
- scripts/npc.gd: identidade, rotina simples e diálogos contextuais.
- scripts/gather_node.gd: pontos de coleta e regeneração.
- scripts/materials.gd: catálogo de materiais.
- scripts/world_clock.gd: regras de relógio, noite e clima.
- scripts/world_ambient.gd: apresentação visual do tempo e clima.
- scripts/inventory.gd: painel de inventário.
- scripts/journal.gd: diário da jornada.

## 3. Fluxo atual

1. O projeto abre a cena principal.
2. GameState carrega o save local, se existir.
3. A interface apresenta a criação de personagem ou a origem do personagem ativo.
4. O jogador entra no mapa correspondente à raça inicial.
5. O mapa cria jogador, NPCs, locais, nós de coleta e HUD.
6. Interações atualizam o estado global.
7. O estado é salvo em JSON.

## 4. Persistência e compatibilidade

- Arquivo: user://world_state.json.
- Formato: JSON.
- A estrutura contém campos versionados, atualmente com versão 1.
- Campos ausentes em saves antigos recebem valores padrão durante o carregamento.

Regras obrigatórias para futuras alterações:
1. Não remover campos de save sem migração.
2. Não apagar legados ao criar novo personagem.
3. Testar carregamento de save antigo e save novo.
4. Salvar dados importantes antes de limpar o personagem ativo.
5. Evitar gravar o arquivo a cada frame.

## 5. Arquitetura-alvo

A estrutura desejada está descrita em docs/project_structure.md. A separação prevista inclui:
- Autoloads pequenos.
- Entidades reutilizáveis.
- Mapas e dados de região.
- Sistemas de simulação.
- Interface e painéis.
- Persistência/migrações.
- IA local e gateway online.
- Testes automatizados.

A migração de caminhos deve ser feita em etapas pequenas, com testes passando antes e depois de cada etapa.

## 6. IA de mundo

A IA foi planejada como híbrida, local e online. O Diretor de Mundo deverá coordenar propostas de acontecimentos, mas nunca substituir o motor determinístico.

Fluxo obrigatório:
1. O jogo coleta um contexto limitado e validado.
2. A IA propõe diálogo, narrativa ou evento.
3. Um validador verifica formato, contexto e permissões.
4. O motor verifica regras, recursos e pré-condições.
5. Somente o motor aplica mudanças válidas.
6. O evento aceito é registrado na memória persistente.

A arquitetura detalhada está em docs/ai_world_architecture.md.

## 7. Regras de qualidade

- Não mover scripts sem atualizar todas as referências res://.
- Preservar os arquivos .gd.uid associados aos scripts.
- Não adicionar dependência externa sem documentar versão e licença.
- Não incluir chaves de API no repositório.
- Não declarar integração de IA concluída sem testes online e offline.
- Executar o workflow Godot e realizar testes manuais após mudanças relevantes.
