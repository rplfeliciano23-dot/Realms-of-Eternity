# Roadmap de desenvolvimento

## Marco 1: fundação
- [x] Projeto Godot limpo e cena principal.
- [x] Seleção estrutural de nome e raça.
- [x] Atributos iniciais por raça.
- [x] Origens iniciais humana e élfica.
- [x] Salvamento JSON local.
- [x] Arquivamento de personagem na morte permanente.
- [x] Validar importação e execução no Godot 4.7.2.

## Marco 2: primeiro mapa jogável
- [x] Mapa 2D explorável da Cidade Humana.
- [x] Mapa 2D explorável do Refúgio Élfico.
- [x] Movimento, colisões, câmera e transições.
- [x] Interação básica com objetos e portas.

## Marco 3: mundo vivo
- [x] NPCs com rotina, identidade, memória e diálogo contextual.
- [x] Registro de locais visitados e feitos relevantes.
- [x] Reações a legados de personagens falecidos.
- [x] Dia/noite, clima e eventos locais.

## Marco 4: sobrevivência e criação
- [x] Coleta de materiais e inventário.
- [ ] Propriedades físicas dos materiais.
- [ ] Fabricação experimental por combinação de componentes.
- [ ] Ferramentas, oficinas e guildas específicas de cada cidade.

## Marco 5: aventura e expansão
- [ ] Combate e consequências persistentes.
- [ ] Progressão por prática e conhecimento.
- [ ] Novas raças, regiões, cidades, vilas e castelos.
  - [x] Etapa 1 (2026-12-06, só no clone local): Floresta da Travessia (2560×1920) a ligar o Portão da Cidade Humana à Trilha do Refúgio Élfico, estrada até ao marco "Fim da Estrada" e só trilha daí em diante, primeira masmorra escondida com sala interior, tela de mapa-múndi (M), desenho do mundo em `docs/world_map.md`. Testes: importação + 180 frames das 5 cenas e runtime ALL_PASS, 268 checks.
- [ ] Ecossistemas, criaturas e relações entre povos.

## Critério de qualidade
Cada marco termina com execução no engine e testes reproduzíveis. Sistemas devem ser jogáveis e conectados aos dados, não apenas botões ou telas decorativas.
