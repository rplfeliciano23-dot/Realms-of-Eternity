# WILD FRONTIER 2D — expansão de sobrevivência e mundo

Este documento transforma a direção criativa aprovada em um plano técnico executável. Terraria, Minecraft e Stardew Valley são referências de gênero e mecânicas; o jogo mantém personagens, arte, mundo, conteúdo e identidade próprios.

## Pilares de design

- Sobrevivência: vida, fome, sede, alimento preparado, abrigo e riscos ambientais.
- Exploração: mundo por chunks, regiões, cavernas, rios, riachos, lagos, praias e oceanos.
- Coleta e mineração: recursos no chão, árvores, rochas, minérios e ferramentas com progressão.
- Vida rural: canteiros, sementes, irrigação, crescimento, colheita e animais de fazenda.
- Criação e construção: receitas, blocos, paredes, pisos, cercas, portas, telhados e estações.
- Progressão: materiais e equipamentos de qualidade crescente, sem retirar a liberdade de construir e explorar.

## Conteúdo catalogado nesta etapa

### Materiais e blocos

O catálogo inclui terra, grama, areia, argila, fibras, madeira, pedra, granito, mármore, calcário, ardósia, cobre, ferro, prata, ouro, carvão, vidro, tijolos, couro, penas e lã.

Os blocos de construção incluem variantes de troncos, tábuas, palha, terra, grama, areia, argila, pedra, pedregulho, granito, mármore, ardósia, calcário, tijolo, vidro, cercas, pisos, portas, telhados e muralhas.

### Ferramentas e estações

Machados, picaretas, enxadas, pá, foice, vara de pesca, martelo, serra e balde. Estações catalogadas: fogueira, bancada, fornalha, forno, defumador e moinho.

### Agricultura

Cenoura, batata, alface, tomate, cebola, abóbora, milho, trigo, arroz e morango. Cada cultura tem semente, item colhido, tempo de crescimento, rendimento, possibilidade de rebrota e estações adequadas.

### Animais

Galinha, pato, vaca, porco, ovelha e cabra. O catálogo define alimento, maturidade, produto periódico, rendimento de carne e subproduto. A galinha pode produzir ovos; vacas e cabras, leite; ovelhas, lã. O abate é tratado como ação de jogo não gráfica e gera os itens definidos para cada espécie.

### Alimentos e processamento

O catálogo inclui ovos, leite, carnes, peixes, frutas, verduras, legumes, trigo, farinha, pão, queijo, manteiga, bacon, linguiça, omelete, salada, sopa e alimentos preparados.

## Sistemas novos

- `addons/survival_core/content_catalog.gd`: definições centrais de itens, blocos, culturas, animais, biomas e receitas.
- `scripts/systems/farming_system.gd`: canteiros, plantio, irrigação, crescimento por dia, colheita, rebrota e serialização.
- `scripts/systems/animal_system.gd`: criação, alimentação, água, saúde, produção periódica, reprodução, coleta e rendimento não gráfico do abate.
- `scripts/systems/building_system.gd`: colocação e remoção de blocos em grade com consumo e devolução de materiais.
- `scripts/systems/cooking_system.gd`: receitas e processamento condicionados à estação de trabalho.
- `scripts/systems/crafting_system.gd`: livro de receitas populado a partir do catálogo central.

Os sistemas recebem uma instância de `Inventory` e possuem métodos `to_save()` / `load_save()` quando precisam persistir estado. Isso permite integrar as interfaces e o salvamento principal sem duplicar regras de inventário.

## Moradia e construção inicial

O personagem começa sem casa, cabana ou abrigo pronto. O mundo não cria uma moradia inicial e o sistema de construção começa com a lista de blocos vazia. A primeira opção de moradia é um abrigo de madeira, construído pelo botão ABRIGO quando o jogador reúne 12 madeiras e 4 pedras. Os materiais vêm da coleta e mineração; não são entregues gratuitamente no início. A estrutura é desenhada no mundo, respeita a ordenação visual por profundidade e fica registrada no salvamento. A remoção e a expansão para paredes, pisos, portas, cercas e telhados serão evoluídas em etapas seguintes.

## Mundo, biomas e água

O gerador passa a reconhecer dez biomas: floresta, planícies, deserto, neve, pântano, selva tropical, montanhas, praia, oceano e costa. Cada chunk recebe recursos compatíveis com o bioma.

A hidrografia inclui uma curva de rio e um curso de riacho gerados por funções determinísticas de coordenadas globais. Assim, os segmentos calculados em chunks vizinhos mantêm continuidade. Lagos continuam sendo pontos de água local. Oceano recebe terreno azul com ondulações; rios e riachos recebem margens e água desenhadas por segmento. Oceanos e cursos d'água são bloqueados pela colisão nesta primeira implementação.

## Estado honesto da integração

A integração jogável de agricultura está conectada ao mundo 2D: FAZENDA cria um canteiro e planta cenoura usando sementes iniciais; o mesmo botão rega o canteiro mais próximo; PEGAR colhe quando a cultura amadurece; os canteiros e o inventário agrícola são desenhados e salvos no arquivo local. O crescimento avança na virada do dia do protótipo.

A criação de animais também tem sua primeira ligação com o mundo: galinha, vaca e porco aparecem perto do ponto inicial; ANIMAL alimenta e, no segundo toque, fornece água ao animal próximo; PEGAR recolhe ovos ou leite quando estiverem prontos; ATACAR permite o abate não gráfico e adiciona carne e subprodutos à mochila. O estado dos animais e seus produtos é salvo. Galinhas e vacas precisam atingir maturidade e receber cuidados em cada dia para produzir; o porco fornece carne e couro no abate. O personagem começa sem moradia e pode construir o primeiro abrigo após reunir 12 madeiras e 4 pedras; a estrutura é salva junto com o mundo. Ainda faltam sprites finais, animações de construção, estruturas modulares completas, pontes, cavernas e estações do ano.

## Ordem de integração recomendada

1. Migrar os contadores legados para o inventário central sem perder os saves existentes.
2. **Concluído parcialmente:** ligar FAZENDA e PEGAR a plantio, rega e colheita de cenoura, com salvamento local.
3. **Concluído inicialmente:** renderizar canteiros e estágios de crescimento por desenho vetorial leve.
4. Renderizar animais de fazenda com estados visuais e ligar alimentação, água, ovos, leite, lã e reprodução.
5. Adicionar modo de construção com seleção de blocos, rotação e validação de suporte.
6. Conectar bancada, fornalha, moinho, fogueira, forno e defumador às receitas.
7. Expandir rios com pontes, lagos, praias, travessia marítima, pesca e cavernas.
8. Testar em Android real, com atenção a desempenho, toque multitoque, salvamento e retomada.

## Validação

O workflow Godot importa o projeto, inicia a cena principal em modo headless e executa `tests/survival_system_smoke_test.gd` para validar catálogo, agricultura, animais, construção, cozinha, biomas e dados de água.


## Inventário em grade e construção modular

O inventário passou a usar uma grade visual de 24 espaços com pilhas, seleção de item e barra rápida de nove espaços, com interface adaptada ao toque. O modo CONSTRUIR abre um catálogo de peças. O jogador marca no terreno os projetos de fundação de pedra, parede de madeira, porta, janela, telhado e cerca. Cada marcação permanece como planta translúcida e é salva; a peça só passa a existir quando o jogador chega perto e usa PEGAR para entregar os materiais exigidos. As peças concluídas são desenhadas no mundo e participam da colisão e da ordenação por profundidade. A primeira versão oferece seleção por toque; movimentação livre de pilhas, divisão de stacks, rotação de peças e construção em arrastar ficam para refinamentos posteriores.
