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
