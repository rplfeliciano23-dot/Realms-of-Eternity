# Realms of Eternity

**RPG 2D de fantasia, mundo persistente e histórias emergentes.**

Projeto desenvolvido em **Godot 4.7.2**, com GDScript. O objetivo é construir um RPG de fantasia em que o jogador cria sua própria trajetória, explora regiões distintas, conhece povos, aprende ofícios e deixa consequências que permanecem no mundo.

> **Estado atual:** protótipo jogável em evolução. Os sistemas descritos abaixo existem no código-fonte, mas esta branch está recebendo uma nova rotina de validação automatizada. Não considere uma funcionalidade validada apenas porque está documentada.

## Visão do jogo

- Exploração sem campanha principal obrigatória.
- Humanos e elfos como origens iniciais.
- Cidade Humana e Refúgio Élfico como primeiras regiões.
- NPCs com rotinas simples, diálogos contextuais e memória local.
- Dia/noite, clima e acontecimentos locais.
- Coleta de materiais, inventário e memória de legado.
- Morte permanente planejada como regra do mundo; o arquivamento do personagem já existe no estado global, mas ainda não há um ciclo completo de combate e morte conectado.

## O que já existe no código

| Área | Estado |
|---|---|
| Criação de personagem | Nome, raça e atributos iniciais; humanos e elfos selecionáveis |
| Mapas iniciais | Cidade Humana e Refúgio Élfico |
| Movimento | Personagem com movimento em oito direções por teclado |
| Interação | NPCs, locais e nós de coleta; seleção de alvo com Tab |
| NPCs | Rotas simples, diálogo contextual e memória de conversas |
| Legado | Registro de visitas, feitos, personagens falecidos e homenagens |
| Mundo | Relógio, dia/noite, clima e eventos locais |
| Coleta | Madeira, pedra, ferro, ervas, cogumelo e cristal |
| Inventário | Capacidade total de 50 unidades |
| Diário | Visitas, feitos, conversas, eventos e legados |

Consulte [docs/status.md](docs/status.md) para distinguir código existente, funcionalidades provisórias e trabalho ainda não implementado.

## O que ainda não está implementado

- Sistema completo de combate e morte conectado ao gameplay.
- Crafting experimental por combinação livre de materiais.
- Progressão de habilidades por prática.
- Guildas funcionais, economia simulada e política entre facções.
- Mundo aberto contínuo e simulação de regiões fora da presença do jogador.
- Diretor de Mundo e IA híbrida local/online.
- Editor visual completo de personagens e aparência final das raças.
- Integração do pacote de arte enviado com os mapas.

O botão **Explorar os arredores** na tela inicial ainda apresenta uma página provisória. Ele não representa uma terceira região jogável.

## Executar localmente

1. Instale o Godot **4.7.2**.
2. Abra o Godot e importe a pasta deste repositório.
3. Abra project.godot.
4. Execute a cena principal (scenes/main.tscn).

O save local fica em user://world_state.json. Ele contém o personagem ativo, legados, eventos, memória de NPCs, inventário, estado dos nós de coleta, homenagens, relógio e clima. Não apague esse arquivo se quiser preservar sua jornada.

## Estrutura atual

- project.godot: configuração do projeto e autoload.
- scenes/: cenas de entrada e mapas.
- scripts/autoload/: estado global e persistência.
- scripts/: scripts de mapas, entidades, interface e sistemas de mundo ainda em processo de separação.
- docs/: design, arquitetura, status e planejamento.
- realms-art-pack.zip: pacote-fonte enviado para análise; ainda não integrado como recurso dos mapas.

A estrutura-alvo para a próxima refatoração está em [docs/project_structure.md](docs/project_structure.md). Os scripts não foram movidos nesta etapa para evitar quebrar caminhos de recursos antes da validação automatizada.

## Documentação

- [Estado real do projeto](docs/status.md)
- [Design do jogo](docs/game_design.md)
- [Arquitetura atual e evolução](docs/architecture.md)
- [Arquitetura da IA de mundo](docs/ai_world_architecture.md)
- [Estrutura de pastas](docs/project_structure.md)
- [Roadmap](docs/roadmap.md)
- [Validação e testes](docs/testing.md)

## Validação

O repositório passa a incluir um workflow de validação com Godot 4.7.2 e um teste de inicialização das cenas principais. O resultado deverá ser conferido na aba **Actions** do GitHub após a execução do workflow.

A validação automatizada de inicialização não substitui testes manuais de controles, equilíbrio, interface, persistência e jogabilidade.

## Princípios de engenharia

1. Preservar funcionalidades e saves existentes.
2. Separar responsabilidades antes de ampliar sistemas.
3. Validar alterações no Godot 4.7.2.
4. Não declarar recursos como concluídos sem evidência de teste.
5. Tratar respostas de IA como propostas; o motor do jogo valida qualquer alteração de estado.
6. Manter o jogo essencial funcional sem conexão com a internet.
