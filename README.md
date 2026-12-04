# WILD FRONTIER 2D

Jogo de sobrevivência 2D para Android, desenvolvido em Godot 4.7.2.

## Estado atual

O projeto inicia pela cena 2D `scenes/main.tscn`, com renderizador Compatibility e orientação horizontal. O mundo já possui movimento por teclado/joystick touchscreen, coleta de recursos, fome, sede, ciclo dia/noite, fabricação de fogueira e salvamento local.

## Atualização visual HD

A primeira camada de arte original foi integrada em `art/hd/`: terreno ilustrado, árvores em três variantes, vegetação, rocha, personagem explorador, fogueira, lagoa e elementos de cenário. O script da cena principal desenha o terreno e regiões de um atlas SVG, mantendo os sistemas de jogo existentes.

A arte usa vetores escaláveis com sombreamento, contornos orgânicos e detalhes em camadas. A etapa seguinte poderá incluir animações direcionais do personagem, animais, partículas, interface com ícones e áudio ambiente.

## Abrir

1. Instale Godot 4.7.2 Standard.
2. Importe este diretório pelo Godot Project Manager selecionando `project.godot`.
3. Aguarde a importação dos arquivos SVG e execute a cena principal.

## Compatibilidade

- Godot 4.7.2
- GDScript
- Renderer Compatibility / OpenGL ES
- Android em orientação horizontal
- Resolução lógica: 960 × 540


## Direção visual 2.5D

O projeto está adotando uma apresentação 2.5D: controles e simulação continuam em 2D, enquanto os elementos recebem volume visual por sombras de contato, faces iluminadas, laterais com profundidade e leitura de planos. Nesta etapa, árvores, rochas, personagem e peças de construção receberam reforços de profundidade, mantendo a renderização leve e compatível com GL Compatibility em dispositivos móveis. A evolução seguinte é substituir gradualmente os desenhos provisórios por sprites HD com volume, materiais e iluminação coerentes.

## Melhorias de movimentação, água e interação

- Movimento com resposta mais rápida, aceleração e desaceleração refinadas.
- Rios, riachos e lagoas agora permitem travessia a nado, com velocidade reduzida, animação visual de natação e barra de fôlego.
- O fôlego se recupera ao sair da água; nadar sem fôlego reduz a velocidade e causa dano gradual, incentivando alcançar a margem.
- O dash fica indisponível durante a natação para evitar impulsos irreais na água.
- Ataques e uso de estações/portas consideram a direção para a qual o personagem está olhando.
- Dicas contextuais apontam árvores, rochas, arbustos, criaturas e recursos coletáveis próximos.

## Sistemas 2.5D em desenvolvimento

A branch de integração também preserva o streaming procedural por chunks, cinco biomas, fauna que reage à proximidade do jogador, inventário básico e ordenação dos objetos pelo eixo Y. A camada visual HD usa um atlas SVG compartilhado e uma textura de grama repetível, sem remover os sistemas de jogo existentes. Consulte `docs/2_5d_visual_pipeline.md` para o pipeline e os limites da integração.


## Expansão de sobrevivência e vida rural

A direção de longo prazo inclui agricultura, criação de animais, cozinha, construção modular, materiais variados e mundo procedural com rios, riachos, lagos, praias, oceanos e dez biomas. Os novos catálogos e sistemas modulares estão documentados em [docs/expanded_survival_world.md](docs/expanded_survival_world.md). A agricultura já tem uma primeira integração jogável: botão FAZENDA para preparar/plantar e regar canteiros, PEGAR para colher, culturas desenhadas em estágios e persistência no salvamento local. Galinha, vaca e porco já aparecem no mundo: ANIMAL alimenta e fornece água, PEGAR recolhe ovos/leite prontos e ATACAR realiza o abate não gráfico. Os dados dos animais também são salvos. O personagem começa sem casa pronta: o botão ABRIGO constrói a primeira cabana por 12 madeiras e 4 pedras, e a estrutura é persistida no save. Pato, ovelha, cabra, reprodução, construção modular avançada e cozinha aguardam integração de interface e mundo.


### Inventário e casas modulares

Inventário em grade de 24 espaços, pilhas de itens, seleção e barra rápida de 9 espaços. No modo CONSTRUIR, marque fundações, paredes, portas, janelas, telhados e cercas no terreno; as plantas são salvas e exigem entrega de materiais no local para virar estruturas concluídas.

### Etapa 2.5D — volume do personagem
- O personagem recebe planos de sombra e luz no traje, costuras, cinto, fivela, bolsa traseira e detalhes de rosto/cabelo desenhados por código.
- A silhueta, as oito direções, a animação de caminhada, a natação e o sistema de ferramentas continuam usando o mesmo controlador 2D.
- Os detalhes são vetoriais e leves, sem texturas adicionais ou mudança de renderer.
