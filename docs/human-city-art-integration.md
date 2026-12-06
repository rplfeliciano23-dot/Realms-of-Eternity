# Integração visual da Cidade Humana

## Objetivo
Aplicar o pacote artístico original à Cidade Humana sem alterar o desenho do mapa, os pontos de interesse, as rotinas dos NPCs, a coleta, as interações, o relógio ou o sistema de salvamento.

## Fonte dos recursos
Os PNGs são lidos diretamente de `assets/art/source/realms-art-pack.zip` por `scripts/art_pack.gd`. O ZIP original permanece intacto e não é extraído nem convertido durante a alteração do repositório.

## Primeira etapa
- Protagonista: `player_human.png` ou `player_elf.png`, conforme a raça ativa.
- NPC Marta: `marta.png`.
- NPC Borin: `borin.png`.
- Recursos: `node_wood.png`, `node_stone.png`, `node_iron.png`, `node_herbs.png`, `node_mushroom.png` e `node_crystal.png`.
- Cidade: `ground_city.png`, `ground_street.png`, `market.png`, `forge.png`, `house.png`, `fountain.png` e `memorial.png`.

## Preservação de gameplay
As áreas físicas dos edifícios continuam independentes das imagens. O jogador e os NPCs mantêm os seus nós `CharacterBody2D`, colisões, velocidades, waypoints, sinais e diálogos. Os nós de coleta mantêm as áreas de alcance, quantidade de coletas, persistência e regeneração. As coordenadas de mapa e os pontos de interação não são redesenhados nesta etapa.

## Limitações conhecidas
- O pacote fornece imagens estáticas, não spritesheets de animação.
- Escalas e pivôs iniciais são valores de integração e precisam de inspeção visual no APK.
- As texturas de terreno devem ser verificadas quanto a repetição e emendas.
- Ordenação Y de personagens e objetos altos ainda requer validação visual e ajustes específicos.
- O Refúgio Élfico e as outras cidades não são alterados por esta etapa.

## Validação
O workflow `.github/workflows/human-city-art-integration.yml` importa o projeto com Godot 4.7.2, executa a cena da Cidade Humana e faz um smoke test da cena principal. A validação headless confirma carregamento e ausência de falhas fatais, mas não substitui o teste visual no dispositivo Android.
