# Roadmap de desenvolvimento

Este roadmap distingue código já presente de validação e integração ainda pendentes. Um item só deve ser marcado como concluído quando estiver implementado, conectado ao jogo e testado.

## Marco 0: fundação e qualidade

- [x] Projeto Godot 4.7.2 e cena principal.
- [x] Configuração do autoload e persistência JSON.
- [ ] Workflow automatizado de importação e smoke test aprovado na branch principal.
- [ ] Testes de regressão de save antigo e save novo.
- [ ] Estrutura de pastas refatorada sem quebrar referências.

## Marco 1: personagem e origens

- [x] Criação de personagem com nome e raça.
- [x] Atributos iniciais por raça.
- [x] Seleção inicial limitada a humano e elfo.
- [x] Origens Cidade Humana e Refúgio Élfico.
- [ ] Editor visual de aparência e personalização detalhada.
- [ ] Validação manual completa do fluxo de criação.

## Marco 2: regiões iniciais

- [x] Cena da Cidade Humana.
- [x] Cena do Refúgio Élfico.
- [x] Movimento e colisões básicos.
- [x] Locais interativos e transição de retorno.
- [ ] Exploração de áreas externas conectadas aos mapas.
- [ ] Arte final integrada aos mapas e animações definitivas.

## Marco 3: habitantes e memória

- [x] NPCs com identidade e rotas simples.
- [x] Diálogos contextuais programados.
- [x] Contagem de conversas por personagem.
- [x] Registro de visitas, feitos e linha do tempo.
- [x] Memorial, homenagens e reações a legados.
- [ ] Sistema de relacionamentos e reputação mais profundo.
- [ ] Diálogos com IA contextual integrados aos NPCs do mundo.

## Marco 4: tempo e sobrevivência

- [x] Relógio de jogo durante a sessão.
- [x] Ciclo visual de dia e noite.
- [x] Estados climáticos básicos e eventos locais.
- [x] Nós de coleta e regeneração.
- [x] Inventário básico com capacidade.
- [ ] Passagem de tempo entre sessões.
- [ ] Necessidades, sobrevivência e efeitos climáticos no gameplay.

## Marco 5: fabricação e progressão

- [ ] Propriedades físicas e qualidade dos materiais.
- [ ] Fabricação experimental por combinação livre.
- [ ] Ferramentas, armas e armaduras fabricáveis.
- [ ] Progressão de habilidades por prática.
- [ ] Guildas, ofícios e serviços funcionais.

## Marco 6: combate e legado completo

- [ ] Combate funcional.
- [ ] Dano, saúde, condições e morte integrados ao gameplay.
- [ ] Morte permanente testada de ponta a ponta.
- [ ] Arquivamento do personagem e preservação do mundo validados.
- [ ] Consequências de longo prazo e memória social.

## Marco 7: IA de mundo híbrida

- [ ] Diretor de Mundo local determinístico.
- [ ] Simuladores de economia, facções e ecossistema.
- [ ] Memória permanente, social e temporária.
- [ ] Gateway para provedor online configurável.
- [ ] Validação rígida de respostas e eventos propostos pela IA.
- [ ] Modo offline com funcionalidades essenciais.
- [ ] Testes de custo, latência, falhas de rede e segurança.

## Marco 8: expansão do universo

- [ ] Raças jogáveis: anões, ogros e homens-lobo.
- [ ] Novas cidades, vilas, castelos e biomas.
- [ ] Criaturas e ecossistemas regionais.
- [ ] Facções, política, comércio e conflitos.
- [ ] Mundo persistente com simulação inteligente fora da presença do jogador.

## Critério de conclusão

Cada marco precisa de:
1. Implementação funcional.
2. Integração com o estado e os dados do jogo.
3. Teste automatizado quando aplicável.
4. Teste manual no Godot.
5. Documentação atualizada.
6. Nenhuma regressão conhecida em recursos anteriores.
