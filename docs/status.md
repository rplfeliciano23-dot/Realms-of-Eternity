# Auditoria do estado atual

**Base auditada:** branch main, commit 64b6cc53278e83d8822234e8a697a3e57665f71c (6 de dezembro de 2026).

Este documento descreve o que foi encontrado no código atual. A presença de um script ou função não significa que o fluxo inteiro esteja integrado ou validado em execução.

## Implementado no código atual

### Fundação
- Projeto Godot 4.7.2 com renderer GL Compatibility.
- Cena principal e autoload GameState.
- Criação de personagem por nome e raça.
- Atributos iniciais definidos por raça.
- Seleção inicial limitada a humanos e elfos.
- Save local em JSON com preenchimento de padrões para campos ausentes.

### Regiões
- Cena Cidade Humana.
- Cena Refúgio Élfico.
- Mapas maiores que a viewport, com câmera e colisões.
- Locais interativos e retorno à tela principal.
- Construção visual dos mapas por formas e cores geradas por código.

### NPCs e legado
- NPCs com identidade e rotas simples entre pontos.
- Diálogos contextuais programados.
- Contagem de conversas por NPC para o personagem ativo.
- Reações programadas à raça, locais visitados, feitos e legados.
- Registro de visitas, feitos e acontecimentos.
- Memorial e homenagem a personagens falecidos.
- Diário com histórico e legado.

### Tempo e coleta
- Relógio que avança durante a partida.
- Ciclo visual de dia e noite.
- Estados climáticos: limpo, nublado, chuva e neblina.
- Eventos locais de feira, noite de lua e chuva.
- Seis materiais coletáveis.
- Nós com três coletas e regeneração após seis horas de jogo.
- Inventário com capacidade de 50 unidades.

## Implementado parcialmente ou provisório

- **Morte permanente:** GameState tem função para arquivar o personagem e limpar o slot ativo. Não foi encontrado um sistema de combate que acione a morte no fluxo normal de jogo.
- **Mundo persistente:** save local preserva personagem, eventos e legados, mas o relógio não avança entre sessões.
- **NPCs inteligentes:** possuem rotina e diálogo contextual baseado em regras; não utilizam IA generativa na versão atual.
- **Exploração:** existem dois mapas iniciais. O botão "Explorar os arredores" da tela inicial leva a uma página informativa provisória.
- **Arte:** mapas e personagens são desenhados por código. O pacote realms-art-pack.zip está no repositório, mas não está integrado às cenas atuais.
- **Raças:** dados das cinco raças existem, mas apenas humanos e elfos podem iniciar personagem.

## Ainda não implementado

- Combate, saúde, dano e morte conectados ao gameplay.
- Crafting experimental e combinação livre de materiais.
- Propriedades de peso, resistência, durabilidade e qualidade dos materiais.
- Progressão de habilidades por prática.
- Guildas funcionais.
- Economia e política simuladas.
- Ecossistemas e comportamento avançado de criaturas.
- Simulação de regiões distantes.
- Passagem de tempo entre sessões.
- Diretor de Mundo.
- IA local e gateway online integrados.
- Memória de mundo alimentada por IA.
- Editor detalhado de aparência e animações finais.

## Problemas de organização identificados

1. human_city.gd e elf_refuge.gd concentram muitas responsabilidades e repetem estruturas.
2. GameState reúne persistência, personagem, legado, inventário, clima e relógio em um único autoload.
3. Scripts de entidades, UI e sistemas estão misturados diretamente em scripts/.
4. A documentação anterior descrevia marcos como testados, mas a main atual não continha workflow nem suíte de testes.
5. Não havia uma pasta tests na árvore atual.
6. O pacote de arte está na raiz e ainda não possui documentação de integração específica.

## Ordem recomendada de correção

1. Estabelecer validação automatizada de importação e inicialização.
2. Corrigir erros reais encontrados pelo Godot e pelos testes.
3. Criar testes de regressão para save, inventário, relógio e legado.
4. Extrair componentes comuns dos mapas.
5. Separar entidades, UI e sistemas em diretórios por responsabilidade.
6. Dividir GameState sem alterar o formato de save.
7. Integrar assets após conferir conteúdo, licença e escala.
8. Implementar a arquitetura de IA somente depois de estabilizar a base.

## Limites desta auditoria

A revisão foi feita pela árvore, configuração, cenas, documentação e leitura dos scripts publicados no GitHub. O ambiente desta execução não possui o Godot instalado localmente. Portanto, nenhum resultado de execução local é alegado. O workflow adicionado nesta branch deverá fornecer a primeira validação automatizada reproduzível.
