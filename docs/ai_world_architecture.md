# Arquitetura da IA de mundo

## 1. Decisão de produto

A decisão do projeto é utilizar IA principalmente como **inteligência de mundo**, com funcionamento híbrido:
- Sistemas locais para regras, simulação e continuidade offline.
- IA online opcional para interpretação, narrativas e propostas de conteúdo mais ricas.

A IA não deve ser necessária para iniciar o jogo, mover o personagem, coletar, lutar, salvar ou carregar uma partida.

## 2. Princípio de autoridade

**A IA propõe. O motor valida. O mundo executa.**

O modelo de IA nunca recebe autoridade direta para editar o save, inventário, atributos, economia ou estado de entidades.

Toda proposta deve ser convertida em dados estruturados, validada e aplicada por sistemas do jogo.

## 3. Componentes previstos

### World Director
Coordenador local que:
- Observa sinais e eventos do mundo.
- Decide quais sistemas precisam atualizar.
- Prioriza acontecimentos relevantes.
- Controla frequência e orçamento de chamadas online.
- Registra resultados aceitos na memória do mundo.

### Simuladores locais
Sistemas determinísticos em GDScript:
- Economia: estoque, produção, oferta, procura e preços.
- Facções: relações, confiança, alianças e conflitos.
- Ecossistema: recursos, criaturas e ciclos regionais.
- Eventos: condições, prioridades, duração e resolução.
- História: registro cronológico e consequências.

Esses simuladores devem continuar funcionando sem conexão.

### AI Gateway
Camada única de comunicação com provedores online. Responsabilidades:
- Selecionar o provedor configurado.
- Construir requisições com contexto mínimo.
- Aplicar timeout, limite de tamanho e tratamento de falhas.
- Não expor chaves em logs ou arquivos versionados.
- Retornar dados estruturados ao validador.

### Local AI
O modo local pode utilizar regras, tabelas, modelos pequenos ou um serviço local opcional. A simulação essencial não deve depender de um modelo local pesado.

### Response Validator
Verifica:
- Estrutura e tipos dos campos.
- IDs de NPCs, locais, itens e facções existentes.
- Limites de tamanho e frequência.
- Compatibilidade com o estado atual.
- Ausência de comandos arbitrários ou conteúdo executável.

### World Memory
Três categorias:
1. Permanente: mortes, guerras, descobertas e feitos históricos.
2. Social: relações, reputação, rumores e vínculos.
3. Temporária: estoques, eventos recentes e situações em andamento.

O histórico de personagens falecidos deve permanecer consultável.

## 4. Fluxo de um acontecimento

1. Um simulador local detecta uma condição.
2. O World Director cria um contexto pequeno e sem dados desnecessários.
3. Se a IA online for útil e estiver disponível, recebe uma solicitação limitada.
4. A IA retorna uma proposta estruturada.
5. O Response Validator verifica os dados.
6. O sistema de domínio verifica pré-condições e regras.
7. O motor aplica ou rejeita a proposta.
8. O resultado válido é salvo na World Memory.
9. NPCs e interfaces consultam o estado atualizado.

Em caso de timeout, erro, resposta inválida ou falta de internet, o simulador local continua e usa conteúdo determinístico de contingência.

## 5. Exemplos de uso

### Escassez de ferro
O simulador econômico detecta estoque abaixo do limite. O World Director pode solicitar rumores e explicações narrativas. O sistema econômico continua sendo responsável por estoque e preços.

### Ataque a comerciantes
O sistema de eventos registra perdas e locais. A IA pode propor relatos de testemunhas e falas coerentes. O motor decide se a missão ou consequência é válida.

### Legado de personagem falecido
A World Memory fornece fatos registrados. A IA pode redigir uma fala contextual, mas não pode inventar feitos, lugares visitados ou causa de morte.

## 6. Segurança, custo e desempenho

- Não enviar saves completos ao provedor.
- Enviar apenas fatos necessários à tarefa.
- Nunca incluir chaves de API no Git.
- Guardar segredos fora do controle de versão.
- Limitar tokens, tamanho de resposta e chamadas por intervalo.
- Usar cache para conteúdo repetido.
- Não chamar IA por frame.
- Não bloquear o loop de jogo esperando resposta online.
- Validar conteúdo e dados antes de mostrar ou aplicar.
- Fornecer fallback local para todas as funções essenciais.

## 7. Integração gradual

### Etapa A: fundação local
WorldMemory, WorldDirector, fila de eventos e simuladores determinísticos sem IA generativa.

### Etapa B: narrativa online
Gateway e geração de rumores, descrições e diálogos usando fatos reais do jogo.

### Etapa C: eventos contextualizados
A IA propõe eventos e consequências em formato estruturado; os sistemas locais validam e executam.

### Etapa D: simulação híbrida
Atualização regional detalhada, regiões distantes simplificadas e memória persistente entre sessões.

## 8. Estado atual

Esta arquitetura é planejamento. A branch atual ainda não contém World Director, AI Gateway, Response Validator ou simuladores econômicos/políticos/ecológicos. Os diálogos de NPC existentes são programados em GDScript.
