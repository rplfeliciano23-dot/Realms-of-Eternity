# Direção de arte

## Fonte visual principal

O pacote `assets/art/source/realms-art-pack.zip` é a referência visual oficial inicial do **Realms of Eternity**. Ele orienta a aparência do mundo, personagens, criaturas, construções, objetos, efeitos e elementos de interface que forem criados ou integrados futuramente.

O pacote deve ser tratado como material de origem, não como um conjunto de arquivos descartáveis. Seus originais devem permanecer preservados.

## Procedimento obrigatório para novas artes

1. Consultar o pacote de referência antes de criar ou selecionar uma nova arte.
2. Comparar estilo, paleta de cores, proporções, perspectiva, escala, contorno, iluminação e densidade de detalhes.
3. Priorizar assets existentes no pacote quando forem adequados ao propósito.
4. Quando for necessário criar algo novo, manter coerência visual com a referência e com a região/raça/função do elemento.
5. Verificar dimensões, resolução, transparência, animações, formato e licença/termos de uso antes da integração.
6. Guardar os arquivos derivados nas categorias de `assets/art/`, sem sobrescrever o pacote original.
7. Registrar exceções relevantes e decisões de evolução do estilo neste documento.

## Aplicação no jogo

A referência deve orientar, no mínimo:

- personagens jogáveis e NPCs;
- humanos, elfos e futuras raças;
- criaturas, animais e vegetação;
- cidades, refúgios, interiores e regiões selvagens;
- objetos, recursos coletáveis, equipamentos e itens de crafting;
- efeitos ambientais, clima e ciclo de dia/noite;
- ícones, menus, HUD e demais elementos de interface.

## Compatibilidade técnica

A direção visual não substitui os requisitos de implementação. Cada asset precisa ser conferido para uso no Godot 4: escala em pixels, pivô/origem, atlas e margens de tiles, quadros e velocidade de animação, transparência, filtragem e importação. Não converter nem reamostrar os originais sem necessidade.

## Estado atual e pendências

- [x] Pacote original identificado e preservado no repositório.
- [x] Localização do pacote definida em `assets/art/source/`.
- [ ] Inventariar arquivos internos, formatos, dimensões e organização do ZIP.
- [ ] Verificar licenças e atribuições incluídas no pacote.
- [ ] Definir escala-base e convenções de importação no Godot.
- [ ] Integrar assets selecionados gradualmente às cenas existentes.

**Nota:** até que o inventário seja concluído, não declarar que o estilo, as categorias ou os recursos internos do pacote foram integralmente analisados ou integrados.

## Estilo visual observado no pacote

A inspeção visual do conjunto de 28 imagens mostra uma direção coerente de **ilustração 2D pintada à mão**, com acabamento pictórico/texturizado, formas orgânicas, volumes bem definidos e paleta de fantasia medieval natural. Predominam verdes de vegetação, marrons de madeira/pedra/couro e tons quentes, com acentos vivos em recursos mágicos e detalhes.

A linguagem visual não é pixel art. Os elementos aparecem como ilustrações individuais com transparência, enquanto os terrenos são texturas quadradas. Personagens e objetos têm volumes e iluminação pintados, com detalhes suficientes para serem lidos em escala de jogo.

### Regras de continuidade visual

- Usar ilustração pintada e texturizada como padrão; não substituir por pixel art, vetores planos ou arte cartoon simplificada.
- Manter paleta natural e terrosa para ambientes e construções; reservar cores mais saturadas para elementos mágicos, raros ou interativos.
- Personagens devem manter proporções, nível de acabamento, iluminação e riqueza de detalhes compatíveis com os personagens já existentes no pacote.
- Construções, árvores, recursos e objetos devem manter o acabamento de ilustração recortada, com volume e leitura clara sobre o terreno.
- Os quatro terrenos fornecidos devem ser avaliados dentro do mapa real antes de decidir escala, repetição e transições. Não presumir que sejam tiles seamless.
- O banner de origem é uma composição horizontal de cenário, não um tileset.
- Antes de criar variações de personagens existentes, comparar silhueta, roupa, materiais, proporções e tratamento de luz com as referências atuais.

### Características técnicas observadas

- 28 imagens no total, todas PNG.
- 24 imagens em RGBA com transparência e 4 texturas/banner em RGB.
- Personagens e objetos individuais variam aproximadamente de 376 a 768 px de largura e 630 a 768 px de altura.
- Quatro texturas de terreno medem 512 × 512 px.
- O banner de origem mede 2016 × 1008 px.
- As imagens são estáticas (um quadro por arquivo).

Essas observações descrevem o conteúdo visual do pacote. A escala de mundo, pivôs, colisões, animações, margens de tiles e importação final ainda precisam ser validadas dentro do Godot.

