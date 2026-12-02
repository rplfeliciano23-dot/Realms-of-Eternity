# WILD FRONTIER 2D

Jogo de sobrevivencia 2D para Android, desenvolvido em Godot 4.7.2.

## Estado da conversao

O repositorio foi convertido para iniciar pela cena 2D `scenes/main.tscn`, com renderizador Compatibility e orientacao horizontal. Os scripts 3D antigos permanecem no historico e em pastas nao utilizadas pela cena principal; nao sao carregados pelo projeto 2D.

## Recursos ativos do prototipo

- Mundo 2D com vegetacao, trilha, agua, arvores e pedras desenhadas por codigo.
- Movimento por teclado e joystick touchscreen.
- Coleta de madeira e pedra por proximidade.
- Contadores de recursos.
- Fome, sede e ciclo de dia/noite basicos.
- Fabricacao inicial de fogueira (consome recursos).
- Salvamento local de progresso no Android.
- Controles de salvar, criar e coletar.

## Abrir

1. Instale Godot 4.7.2 Standard.
2. Importe este diretorio pelo Godot Project Manager selecionando `project.godot`.
3. Execute a cena principal.

## Proxima integracao

A arte atual e placeholder procedural. Os sprites, tilesets, animais, animacoes, audio e efeitos serao integrados depois de validar cada pacote, sua licenca e o formato. Consulte `ASSET_SOURCES.md`.

## Compatibilidade

- Godot 4.7.2
- GDScript
- Renderer Compatibility / OpenGL ES
- Android em orientacao horizontal
