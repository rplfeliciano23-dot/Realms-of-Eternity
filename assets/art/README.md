# Direção de arte e assets

Este diretório reúne os recursos visuais do **Realms of Eternity**.

## Estrutura

- `source/`: pacotes-fonte originais e materiais de referência, preservados sem alterações.
- `characters/`: sprites, animações e retratos de personagens (quando integrados).
- `environments/`: tilesets, cenários, vegetação, construções e elementos de regiões.
- `ui/`: ícones, molduras, fontes e elementos da interface.
- `effects/`: partículas, efeitos visuais e animações de ambiente.

## Pacote de referência oficial

O arquivo `source/realms-art-pack.zip` é o pacote de arte de referência fornecido para orientar a identidade visual do jogo. Ele deve ser consultado antes de criar, encomendar, gerar ou integrar novas artes.

**Importante:** o ZIP é a fonte original. Não editar nem sobrescrever seu conteúdo. Os arquivos extraídos e adaptados para Godot devem ficar nas pastas de categoria apropriadas, mantendo a origem rastreável.

## Regras de consistência

1. Priorizar o estilo, a paleta, as proporções, o nível de detalhe e a linguagem visual do pacote de referência.
2. Não misturar estilos de arte incompatíveis na mesma região, personagem ou interface.
3. Antes de integrar um asset, verificar resolução, transparência, dimensões, animações, licença e adequação ao uso no jogo.
4. Preservar os arquivos originais; adaptações devem ser cópias derivadas.
5. Se uma nova arte precisar divergir do pacote, registrar a decisão em `docs/art-direction.md` antes de adotá-la como padrão.
6. Não presumir que todo conteúdo do ZIP já está integrado ao jogo. A presença do pacote não significa que seus recursos estejam sendo usados pelas cenas.

