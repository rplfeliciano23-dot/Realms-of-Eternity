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

## Marco 3: reações a legados de personagens falecidos
Cada mapa tem um Memorial dos Caídos — a sudoeste da praça na Cidade Humana, a noroeste da Clareira da Lua no Refúgio Élfico. Pressionar E no memorial presta homenagem ao legado mais recente ainda sem homenagem (regista o feito "Prestou homenagem a <nome>" e um evento na linha do tempo, uma vez por legado); sem legados, ou com todos já homenageados, o memorial mostra o estado e não regista nada de novo. Os NPCs reagem aos legados que passaram pelo seu lugar: choram o falecido pelo nome, raça e causa da morte só na primeira conversa depois da morte; notam a semelhança quando o sucessor tem a mesma raça ou origem do legado; depois da homenagem, contam uma memória com os lugares visitados e os feitos reais do legado; e a primeira saudação de cada NPC a um novo personagem refere o legado mais recente pelo nome. O diário mostra cada legado com a causa da morte em destaque e o marcador de homenageado (com a data). Homenagens, lutos e memórias partilhadas são guardados no save local (versão 1, sem mudar o formato); saves antigos carregam com tudo vazio, sem perder nada.

## Marco 3: diário — registo visível da jornada
O diário (scripts/journal.gd) lê apenas o que já existe no save local e mostra: personagem ativo, locais visitados, feitos, conversas com NPCs (só do personagem ativo, com o nome de cada NPC), linha do tempo dos acontecimentos e legados dos personagens falecidos — com estados vazios claros quando ainda não há nada. Abre pelo botão "Ver registro da jornada" na tela de origem, pelo botão "Diário (J)" no HUD dos dois mapas ou pela tecla J; fechar (botão, Esc ou J) volta ao mesmo sítio, sem mexer na posição do jogador. Não muda o formato do save.

## Marco 3: dia/noite, clima e eventos locais
O mundo tem relógio e clima próprios (scripts/world_clock.gd, scripts/world_ambient.gd): 1 segundo real vale 1 minuto de jogo, um dia dura 24 minutos reais, e o HUD dos dois mapas mostra "Dia N — HH:MM • Clima". O tom do céu muda com a hora (noite azul-escura das 21:00 às 05:00, com estrelas, lua no Refúgio e janelas acesas; amanhecer quente, meio-dia limpo, entardecer roxo) e fica por baixo do HUD, sem esconder texto, diálogo ou diário. O clima é limpo, nublado, chuva (riscas a cair) ou neblina (véu translúcido), com sorteio a cada 2 a 4 horas de jogo. Há três eventos locais, registados na linha do tempo do diário: feira da manhã no Mercado (todos os dias às 08:00, com linha própria da Marta), noite de lua na Clareira da Lua (ao cruzar as 21:00 no Refúgio) e início da chuva. Os NPCs ganham linhas de noite e de chuva no diálogo e, à noite, voltam para junto do ponto inicial em vez de vaguear. Dia, hora e clima são guardados no save local (versão 1, sem mudar o formato); saves antigos carregam com dia 1, 08:00 e limpo, sem perder personagem, legados ou memórias. Não há passagem de tempo entre sessões.

## Marco 4: coleta de materiais e inventário
Os dois mapas têm nós de coleta (scripts/gather_node.gd, scripts/materials.gd): Madeira, Pedra, Ferro, Ervas, Cogumelo e Cristal — pedra e ferro perto da oficina e das muralhas da Cidade Humana, madeira, cogumelos e cristais na floresta do Refúgio, ervas nos dois. Cada coleta rende 1 a 2 unidades; cada nó aguenta 3 coletas e depois esgota (fica mais escuro e mais pequeno, e o prompt diz que está esgotado), voltando a crescer 6 horas de jogo depois. Um nó ao alcance é um terceiro tipo de alvo: o E ativa o mais próximo entre NPC, lugar e nó, e o Tab percorre os três em ciclo. O inventário (scripts/inventory.gd) abre com a tecla I ou o botão "Inventário (I)" no HUD, pausa o jogo como o diário, mostra cada material com quantidade e descrição, o total e a capacidade de 50 unidades — chegar ao limite bloqueia a coleta com uma mensagem. O inventário vive dentro do personagem ativo no save local (versão 1): sobrevive a trocas de mapa e recargas, e na morte permanente é arquivado com o legado. A primeira coleta regista o feito "Primeira coleta" e a primeira coleta de cada material aparece na linha do tempo do diário; o diário mostra também um resumo do inventário.

## Identidade visual — desenho 2D artesanal, fantasia natural
A identidade visual está definida em docs/visual_identity.md e aprovada pelo Rubens a partir de uma prévia-conceito da Cidade Humana ("Gostei desse jeito, tem que ficar assim mesmo"): aquarela com contornos de tinta detalhados, paleta quente (telhados de terracota, reboco creme, calçada bege, verdes sálvia), vista top-down elevada e detalhe alto. O primeiro pack de arte (assets/art/, 28 imagens) cobre os dois jogadores (humano e elfo), os 4 NPCs, os chãos dos dois mapas (com ruas de pedra e trilhas), os edifícios (mercado, oficina, fonte, memorial, casas, moradias, biblioteca, oficina de arcos, Árvore Anciã, árvores), os 6 nós de coleta e a panorâmica da tela de origem. As imagens são geradas sobre fundo magenta e convertidas para PNG com transparência real por tools/chroma_key.py; se uma textura faltar, o jogo volta ao retângulo colorido antigo sem cair. A arte é desenhada por código e continua legível debaixo do tom de noite.

## Marco 2: Refúgio Élfico jogável
O mapa do Refúgio Élfico (scenes/elf_refuge.tscn, 1920x1280) já pode ser explorado por personagens elfos a partir da tela de origem, pelo botão "Entrar no Refúgio Élfico". Controles: WASD ou setas para mover, E para interagir. Interagíveis: Árvore Anciã (regista o feito "Conheceu a Árvore Anciã"), Biblioteca das Folhas, Oficina de Arcos, Clareira da Lua e Trilha de Saída — as visitas e o feito são registados no save local. A trilha sul (dois toques em E, ou o botão na tela) volta à cena principal. O mapa tem identidade própria de floresta: chão verde, clareiras, trilhas de terra, árvores densas e moradias integradas às árvores.

## Executar
1. Abra a pasta do projeto no Godot 4.7.2 ou compatível com Godot 4.
2. Importe o arquivo project.godot.
3. Execute a cena principal.

## Persistência
O estado do mundo é salvo em user://world_state.json. O arquivo guarda personagem ativo, personagens falecidos, eventos e a memória dos NPCs (npc_memories), além do dia, da hora e do clima actuais, o inventário do personagem ativo, o estado dos nós de coleta e as homenagens, os lutos e as memórias partilhadas dos legados. Não apague esse arquivo se quiser preservar os legados locais.

## Estrutura
- scripts/art.gd: carregamento das texturas de assets/art/ com fallback para os retângulos coloridos.
- scripts/autoload/game_state.gd: estado persistente, raças, eventos, memória de NPCs, morte permanente, relógio e clima, inventário e estado dos nós de coleta, homenagens e reações a legados.
- scripts/materials.gd: materiais coletáveis (nomes, cores, descrições) e regras da coleta.
- scripts/gather_node.gd: nós de coleta (rendimento, esgotamento, crescimento).
- scripts/inventory.gd: painel do inventário.
- scripts/world_clock.gd: ritmo do relógio, noite, tons do céu e transições de clima.
- scripts/world_ambient.gd: visuais de dia/noite e clima nos mapas (tom, estrelas, lua, chuva, neblina, janelas acesas).
- scripts/game.gd: fluxo inicial de criação e entrada na origem.
- scenes/main.tscn: cena principal.
- docs/: visão de design, arquitetura e roadmap.

## Estado
Fundação validada no Godot 4.7.2, mapas jogáveis (Cidade Humana e Refúgio Élfico) prontos e testados, NPCs com rotina, memória e diálogo contextual prontos e testados, diário com o registo visível da jornada pronto e testado, dia/noite, clima e eventos locais prontos e testados, e coleta de materiais e inventário prontos e testados. A identidade visual está definida e o primeiro pack de arte está integrado; a qualidade visual (estilo, costuras, proporções) ainda precisa de avaliação no editor — os testes headless só provam que as texturas carregam e as cenas correm.
