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

## Executar
1. Abra a pasta do projeto no Godot 4.7.2 ou compatível com Godot 4.
2. Importe o arquivo project.godot.
3. Execute a cena principal.

## Persistência
O estado do mundo é salvo em user://world_state.json. O arquivo guarda personagem ativo, personagens falecidos e eventos. Não apague esse arquivo se quiser preservar os legados locais.

## Estrutura
- scripts/autoload/game_state.gd: estado persistente, raças, eventos e morte permanente.
- scripts/game.gd: fluxo inicial de criação e entrada na origem.
- scenes/main.tscn: cena principal.
- docs/: visão de design, arquitetura e roadmap.

## Estado
Fundação inicial em desenvolvimento. A interface é estrutural e provisória; arte, animações, mapas reais e sistemas completos serão desenvolvidos por etapas e validados no Godot antes de serem considerados concluídos.
