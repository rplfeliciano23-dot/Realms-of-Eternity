# Realms of Eternity

**RPG 2D de fantasia, mundo aberto e histórias emergentes.**

O projeto está sendo reconstruído a partir de uma base limpa em Godot 4.7.2. A proposta é um mundo persistente no qual o jogador cria seu personagem, escolhe uma origem, explora livremente, aprende ofícios, combina materiais para fabricar equipamentos e deixa marcas que sobrevivem até mesmo à morte permanente.

## Princípios do jogo
- Não existe uma campanha principal obrigatória.
- O jogador constrói sua própria história por exploração, escolhas, relações e criação.
- Raças influenciam atributos, sem prender o personagem a classes rígidas.
- Cada povo possui cultura, território, cidades e guildas próprias.
- A fabricação valoriza combinação e qualidade dos materiais, não apenas receitas fixas.
- A morte é permanente para o personagem, mas o mundo preserva seu legado.

## Primeira etapa
A fundação implementa criação de personagem, seleção de raça, atributos iniciais, duas origens (Cidade Humana e Refúgio Élfico), salvamento local e estrutura de legado. Anões, ogros e homens-lobo ficam registrados para expansão.

## Marco 2: Cidade Humana jogável
O mapa da Cidade Humana (scenes/human_city.tscn, 1920x1280) já pode ser explorado por personagens humanos a partir da tela de origem, pelo botão "Entrar na Cidade Humana". Controles: WASD ou setas para mover, E para interagir. Interagíveis: Mercado, Oficina do Ferreiro, Fonte da Praça e Portão da Cidade — as visitas e o feito da oficina são registados no save local. O portão sul (dois toques em E, ou o botão na tela) volta à cena principal.

## Marco 3: NPCs com rotina, memória e diálogo contextual
Os dois mapas têm NPCs com identidade, rotina e diálogo (scripts/npc.gd). Na Cidade Humana: Marta, mercadora do mercado, e Borin, ferreiro. No Refúgio Élfico: Elowen, anciã, e Lúthien, arqueira. Cada NPC caminha entre pontos da sua região, pausa durante a conversa e retoma depois. Perto de um NPC, E abre o diálogo (E avança as falas, Esc fecha). As falas variam com a primeira conversa ou repetição, a raça do jogador, feitos e locais já conhecidos e legados de personagens falecidos — o NPC menciona o falecido pelo nome. A memória de cada conversa (quantas vezes o personagem ativo falou com cada NPC) é guardada em `npc_memories` no save local e sobrevive a recarregar; um novo personagem começa do zero com cada NPC.

## Marco 3: diário — registo visível da jornada
O diário (scripts/journal.gd) lê apenas o que já existe no save local e mostra: personagem ativo, locais visitados, feitos, conversas com NPCs (só do personagem ativo, com o nome de cada NPC), linha do tempo dos acontecimentos e legados dos personagens falecidos — com estados vazios claros quando ainda não há nada. Abre pelo botão "Ver registro da jornada" na tela de origem, pelo botão "Diário (J)" no HUD dos dois mapas ou pela tecla J; fechar (botão, Esc ou J) volta ao mesmo sítio, sem mexer na posição do jogador. Não muda o formato do save.

## Marco 2: Refúgio Élfico jogável
O mapa do Refúgio Élfico (scenes/elf_refuge.tscn, 1920x1280) já pode ser explorado por personagens elfos a partir da tela de origem, pelo botão "Entrar no Refúgio Élfico". Controles: WASD ou setas para mover, E para interagir. Interagíveis: Árvore Anciã (regista o feito "Conheceu a Árvore Anciã"), Biblioteca das Folhas, Oficina de Arcos, Clareira da Lua e Trilha de Saída — as visitas e o feito são registados no save local. A trilha sul (dois toques em E, ou o botão na tela) volta à cena principal. O mapa tem identidade própria de floresta: chão verde, clareiras, trilhas de terra, árvores densas e moradias integradas às árvores.

## Executar
1. Abra a pasta do projeto no Godot 4.7.2 ou compatível com Godot 4.
2. Importe o arquivo project.godot.
3. Execute a cena principal.

## Persistência
O estado do mundo é salvo em user://world_state.json. O arquivo guarda personagem ativo, personagens falecidos, eventos e a memória dos NPCs (npc_memories). Não apague esse arquivo se quiser preservar os legados locais.

## Estrutura
- scripts/autoload/game_state.gd: estado persistente, raças, eventos, memória de NPCs e morte permanente.
- scripts/game.gd: fluxo inicial de criação e entrada na origem.
- scenes/main.tscn: cena principal.
- docs/: visão de design, arquitetura e roadmap.

## Estado
Fundação validada no Godot 4.7.2, mapas jogáveis (Cidade Humana e Refúgio Élfico) prontos e testados, NPCs com rotina, memória e diálogo contextual prontos e testados, e diário com o registo visível da jornada pronto e testado. A interface é estrutural e provisória; arte, animações e sistemas completos serão desenvolvidos por etapas e validados no Godot antes de serem considerados concluídos.
