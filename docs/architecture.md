# Arquitetura inicial

## Plataforma
- Engine: Godot 4.7.2 (GDScript).
- RPG 2D para PC.
- Renderização inicial: GL Compatibility.

## Camadas
- **Autoload/GameState:** estado da sessão e persistência local.
- **UI/Fluxo inicial:** coleta nome e raça, confirma criação e encaminha à origem.
- **Cenas de mundo:** separadas por região, com dados compartilhados e identidade visual própria.
- **Sistemas futuros:** inventário, coleta, crafting, NPCs, guildas, combate, progressão e legado.

## Persistência
O protótipo grava JSON em user://world_state.json. O formato tem versão para migrações futuras. Personagem ativo, legados e eventos são armazenados separadamente. A morte permanente arquiva uma cópia completa do personagem antes de limpar o slot ativo.

## Regras de engenharia
1. Sistemas separados por responsabilidade.
2. Dados de conteúdo separados de lógica sempre que fizer sentido.
3. Não declarar funcionalidade concluída sem teste no Godot.
4. Alterações grandes devem preservar dados locais e prever migrações.
5. O legado não pode ser apagado ao criar um novo personagem.
