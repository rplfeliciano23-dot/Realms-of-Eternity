# Pesquisa de conteúdo e complementos — WILD FRONTIER 2D

Data da pesquisa: 2026-12-02
Motor-alvo: Godot 4.7.2
Plataforma prioritária: Android
Direção visual: top-down 2D com profundidade 2.5D hand-painted.

## Critério de seleção

Não importar pacotes inteiros sem inspeção visual. O projeto precisa manter uma identidade artística consistente, boa leitura em telas pequenas e desempenho estável no Android. Os pacotes abaixo foram selecionados por licença CC0 declarada nas páginas oficiais do autor; manter uma cópia da licença incluída em cada download.

## Biblioteca de recursos pesquisada

| Conteúdo | Pacote | Licença declarada | Uso planejado |
|---|---|---|---|
| Árvores, plantas e vegetação | Kenney Foliage Pack | CC0 | Variação de árvores, arbustos e cenário |
| Grama e detalhes naturais | Kenney Foliage Sprites | CC0 | Camadas de chão, flores e detalhes |
| Animais | Kenney Animal Pack Remastered | CC0 | Fauna ambiente e criaturas coletáveis |
| Animais adicionais | Kenney Animal Pack | CC0 | Variações e protótipos de fauna |
| Peixes | Kenney Fish Pack | CC0 | Pesca e ecossistema aquático |
| Efeitos visuais | Kenney Particle Pack | CC0 | Poeira, folhas, impacto, fumaça e faíscas |
| Interface | Kenney UI Pack / UI Pack Adventure | CC0 conforme catálogo do autor | Ícones, painéis e elementos de HUD |
| Itens de sobrevivência | Kenney Survival Kit | CC0 1.0 | Referência para ferramentas, itens e crafting; pacote 3D, não importar diretamente para o mundo 2D |

## Fontes oficiais verificadas

- Foliage Pack: https://kenney.nl/assets/foliage-pack
- Foliage Sprites: https://kenney.nl/assets/foliage-sprites
- Animal Pack: https://kenney.nl/assets/animal-pack
- Animal Pack Remastered: https://kenney.nl/assets/animal-pack-remastered
- Fish Pack: https://kenney.nl/assets/fish-pack
- Particle Pack: https://kenney.nl/assets/particle-pack
- Catálogo de assets e categorias: https://kenney.nl/assets
- Política de licenças e uso comercial: https://kenney.nl/support
- Survival Kit: https://kenney-assets.itch.io/survival-kit

## Diretrizes técnicas adotadas

### Mundo e profundidade
- Manter a jogabilidade top-down 2D.
- Migrar progressivamente de desenho monolítico por código para instâncias de cena reutilizáveis.
- Usar TileMapLayer para terreno em células e camadas independentes para chão, decoração e obstáculos.
- Ativar Y-sort nos elementos móveis e props cuja profundidade dependa da posição vertical.
- Usar colisões apenas nos objetos que realmente bloqueiam o jogador.

### Luz e atmosfera
- Preparar CanvasModulate para ciclo de dia/noite.
- Usar PointLight2D em fogueiras e fontes luminosas.
- Usar LightOccluder2D seletivamente, evitando excesso de luzes dinâmicas em aparelhos móveis.
- Preferir partículas simples e efeitos curtos para folhas, poeira, chuva e fogo.

### Interface
- Manter HUD separado do mundo usando CanvasLayer.
- Inventário precisa refletir os mesmos valores usados pela coleta e pelo crafting.
- Alvos de toque grandes, contraste alto e escala adaptável ao celular.
- Não bloquear o joystick quando painéis estiverem fechados; bloquear a movimentação apenas quando uma janela modal estiver aberta.

### Sistemas de jogo planejados
1. Coleta de madeira, pedra, fibras, frutos e água.
2. Inventário com slots, pilhas, ícones e descrição de itens.
3. Crafting com receitas e requisitos explícitos.
4. Fome, sede, saúde e recuperação por consumíveis.
5. Abrigos e fogueira com utilidade durante a noite.
6. Fauna com estados simples: vagar, fugir, procurar alimento e reagir ao jogador.
7. Clima e variação ambiental sem simulação pesada.
8. Salvamento versionado para permitir novas propriedades sem perder saves antigos.

## Estado real nesta revisão

- O inventário básico da versão 8 já está no script ativo do branch e usa os contadores reais de madeira e pedra.
- O ciclo dia/noite, fome, sede, coleta, crafting de fogueira e salvamento já existem no protótipo.
- Esta pesquisa foi incorporada ao repositório como guia de seleção e integração.
- A etapa visual seguinte adicionou manchas de vegetação e pequenos grupos de flores ao chão, além de ordenar árvores, arbustos, pedras, fogueiras e jogador pela coordenada Y para criar sobreposição de profundidade.
- A ordenação Y está implementada no desenho do mundo; ainda não substitui uma arquitetura futura de cenas individuais com Y-sort nativo.
- Os pacotes externos ainda não foram copiados para `assets/`: isso é intencional. Primeiro precisamos inspecionar os arquivos reais, selecionar apenas os sprites coerentes com o estilo e preservar os arquivos de licença. Não declarar arte externa integrada antes dessa etapa.
- Não substituir os arquivos 3D legados nem alterar a branch principal sem revisão.

## Fauna ambiente — primeira implementação

- O mundo ativo agora instancia logicamente um cervo e dois coelhos.
- Os animais vagam com pequenas mudanças de direção, respeitam os limites jogáveis e fogem quando o jogador entra no raio de aproximação.
- A renderização dos animais participa da ordenação por coordenada Y junto aos demais elementos.
- Os modelos atuais são formas desenhadas por código para validar comportamento e escala; ainda não são sprites externos nem animações de caminhada.
- A fauna ainda não possui coleta, caça, dano, sons ou persistência no salvamento.

## Movimentação dos personagens — primeira melhoria

- O jogador agora acelera gradualmente até a velocidade máxima e desacelera ao soltar o controle, em vez de iniciar/parar instantaneamente.
- A direção predominante do comando atualiza a orientação lógica do personagem.
- O desenho do jogador recebe balanço vertical e passos alternados enquanto se move.
- Cervo e coelhos recebem uma oscilação leve e alternância das pernas sincronizadas com o deslocamento.
- A implementação ainda usa desenhos procedurais; animações por spritesheet e ciclos completos por direção ficam para a integração de arte.

## Próximas integrações recomendadas

1. Baixar e inspecionar Foliage Pack, Foliage Sprites e Animal Pack Remastered.
2. Escolher um único conjunto visual de chão/vegetação para evitar mistura de estilos.
3. Criar cenas reutilizáveis para árvore, rocha, arbusto, recurso coletável e animal.
4. Integrar animações e efeitos somente depois de confirmar importação e desempenho no Android.
5. Testar a cena principal e a cena de preview no CI a cada alteração.

## Orientação visual do personagem — segunda melhoria

- O personagem agora preserva a direção completa do comando, incluindo diagonais, sem alterar a velocidade de deslocamento.
- A renderização diferencia frente, costas e perfil, com detalhes faciais apropriados para cada orientação.
- Braços e pernas acompanham o ciclo de passos com balanço sincronizado ao movimento.
- Esta é uma melhoria procedural de transição. Ainda não substitui spritesheets desenhadas por artista, nem oferece quadros de animação completos para cada direção.
- O próximo salto visual depende da seleção e importação dos arquivos de arte reais, com licença conferida e teste de leitura no celular.

## Colisão com o cenário — etapa de exploração

- O jogador agora colide com árvores, arbustos e pedras fixas, além dos recursos coletáveis ainda presentes no mapa.
- O deslocamento resolve os eixos horizontal e vertical separadamente; ao encostar em um obstáculo, o personagem pode continuar deslizando pela lateral quando houver espaço.
- A colisão usa círculos simples e leves, adequados ao protótipo mobile atual.
- Os obstáculos não são removidos pela colisão; árvores e pedras só deixam de bloquear quando forem coletadas/removidas do mundo.
- Esta etapa ainda não implementa polígonos de colisão por cena nem colisões entre animais e cenário.

## Movimentação da fauna — segunda melhoria

- Cervo e coelhos agora usam aceleração e desaceleração graduais, evitando mudanças instantâneas de velocidade.
- A direção é ajustada progressivamente, produzindo curvas em vez de giros secos.
- O comportamento de passeio inclui pequenas pausas aleatórias.
- Ao detectar o jogador, os animais entram em fuga, aceleram e tentam se afastar.
- A fauna tenta evitar árvores, arbustos e pedras, deslizando pelo eixo livre quando possível.
- A animação de passos acompanha a velocidade efetiva do animal.
- O comportamento continua sendo uma simulação leve por código; ainda não inclui navegação avançada, animações em spritesheet ou testes de execução confirmados no dispositivo.

## Mundo procedural por chunks e biomas — fundação inicial

Foi criado `scripts/world_chunk_generator.gd`, um gerador determinístico de regiões:
- Cada chunk mede 640 × 640 unidades do mundo.
- A geração usa coordenadas e uma semente mundial, para que a mesma região seja recriada de forma consistente.
- Cinco biomas previstos: floresta, planície, deserto, neve e pântano.
- Cada bioma define densidades diferentes de árvores, pedras, arbustos e chance de lagoas.
- O gerador devolve posições em coordenadas globais, preparadas para streaming e salvamento por região.

**Estado desta etapa:** a fundação do gerador foi adicionada ao repositório, mas ainda não está conectada ao movimento, à câmera e à renderização do jogo. Portanto, a barreira do mapa atual ainda não foi removida nesta entrega. A integração jogável exige a próxima etapa: câmera seguindo o jogador, carregamento/descarregamento dos chunks visíveis e colisões/recursos por coordenada global. Não apresentar esta etapa como mundo infinito já funcional.


## Streaming de mundo e câmera — integração inicial

- A cena principal acompanha o jogador com uma câmera lógica centrada na viewport.
- O limite retangular global foi removido do movimento do jogador e da fauna.
- O gerador de chunks está conectado ao mundo ativo: carrega uma grade 5 × 5 ao redor do jogador e libera regiões distantes.
- O terreno é desenhado por bioma e usa uma semente estável por coordenada, incluindo detalhes de chão e lagoas.
- Árvores, pedras e arbustos das regiões carregadas entram na ordenação visual e nas verificações de colisão.
- O streaming ocorre quando o jogador cruza para outra coordenada de chunk. A grade carregada tem raio de dois chunks.
- Limitação atual: recursos gerados ainda não têm estado de coleta persistente por chunk; os recursos iniciais e o salvamento legado continuam existindo. A fauna inicial ainda precisa de spawn/população por bioma e persistência.
- Não foi possível confirmar execução no Godot nesta alteração; testar a cena no editor e no Android antes de considerar o streaming validado.


## Persistência de recursos dos chunks — etapa de exploração

- A ação de coleta agora procura árvores e pedras também nas regiões procedurais carregadas.
- Ao coletar um recurso procedural, a posição global é registrada em `harvested_chunk_positions`.
- O registro é gravado no save JSON junto aos dados antigos, sem remover a compatibilidade dos campos já existentes.
- Quando um chunk é gerado novamente, o sistema remove dele os recursos cujas posições já foram coletadas.
- Recursos coletados não reaparecem apenas porque o jogador saiu da região e voltou.
- A coleta procedural concede 3 madeiras por árvore e 2 pedras por rocha, mantendo a regra do protótipo.
- Limitação: a lista de posições coletadas cresce conforme o jogador explora e ainda não usa compactação por chunk. Arbustos, lagoas, fauna e construções em chunks ainda não têm persistência completa.
- A alteração foi gravada no branch de desenvolvimento; não há confirmação de execução no Godot nesta revisão.


## Otimização de desempenho para Android — etapa inicial

- Reduzida a área de chunks carregados de 5 × 5 para 3 × 3, mantendo uma margem ao redor da câmera.
- A renderização agora ignora chunks inteiros fora da área visível da câmera.
- Objetos de regiões fora da tela deixam de entrar na lista de ordenação Y.
- Detalhes de chão são gerados uma vez por chunk e guardados nos dados, em vez de criar um gerador aleatório e calcular 105 pontos a cada redesenho.
- A densidade de detalhes do solo foi reduzida para 42 pontos por chunk visível.
- As verificações de colisão do jogador e dos animais agora consultam apenas chunks próximos da posição testada.
- A atualização da fauna foi limitada a intervalos de 0,08 s (12,5 atualizações por segundo), reduzindo trabalho de IA e redesenho sem alterar a velocidade de deslocamento do jogador.
- Esta é uma otimização inicial baseada nos gargalos encontrados no código. Ainda é necessário medir FPS e tempo de quadro no dispositivo para calibrar os valores.
