# Validação e testes

## 1. Versão de referência

- Godot 4.7.2.
- Execução headless para integração contínua.
- Testes manuais no editor e em execução normal para interface e jogabilidade.

## 2. Validação automatizada

O workflow em .github/workflows/godot-validation.yml deverá:
1. Baixar a versão oficial Godot 4.7.2 para Linux.
2. Importar o projeto em modo headless/editor.
3. Executar tests/smoke_test.tscn.
4. Falhar se uma cena principal não puder ser carregada ou instanciada.

O smoke test verifica a presença do autoload e carrega a cena principal, Cidade Humana e Refúgio Élfico. Também verifica utilitários básicos de relógio e catálogo de materiais.

## 3. Execução local

Com o executável Godot 4.7.2 disponível no PATH:

    godot --headless --editor --path . --quit
    godot --headless --path . res://tests/smoke_test.tscn

Para validação visual, abrir project.godot no editor e executar a cena principal.

## 4. Checklist manual de regressão

### Personagem
- [ ] Criar humano com nome válido.
- [ ] Criar elfo com nome válido.
- [ ] Rejeitar nome vazio.
- [ ] Confirmar atributos e origem corretos.
- [ ] Confirmar que anão, ogro e homem-lobo continuam indisponíveis no fluxo inicial.

### Mapas
- [ ] Entrar na Cidade Humana.
- [ ] Entrar no Refúgio Élfico.
- [ ] Testar movimento e colisões nas bordas.
- [ ] Testar saída e retorno à tela principal.
- [ ] Confirmar que o HUD não cobre elementos importantes.

### NPCs e memória
- [ ] Conversar com cada NPC.
- [ ] Verificar primeira conversa e repetição.
- [ ] Fechar diálogo com Esc.
- [ ] Confirmar que NPC pausa durante conversa e retoma a rotina.
- [ ] Criar legado e verificar reação contextual.

### Diário e inventário
- [ ] Abrir e fechar diário com botão e tecla.
- [ ] Abrir e fechar inventário com botão e tecla.
- [ ] Confirmar pausa do jogador e dos NPCs durante os painéis.
- [ ] Coletar cada material.
- [ ] Confirmar limite de 50 unidades.
- [ ] Confirmar esgotamento e regeneração dos nós.

### Relógio e clima
- [ ] Confirmar avanço do relógio durante a partida.
- [ ] Confirmar pausa durante diálogos e painéis.
- [ ] Verificar transição de dia/noite.
- [ ] Verificar chuva, neblina e eventos locais.
- [ ] Confirmar persistência após fechar e reabrir o jogo.

### Save e legado
- [ ] Criar save novo.
- [ ] Reabrir save existente.
- [ ] Testar save antigo sem campos adicionados nos marcos recentes.
- [ ] Matar personagem apenas quando o fluxo de combate estiver implementado.
- [ ] Confirmar que legado não desaparece ao criar outro personagem.

## 5. Critério de aprovação

- O workflow precisa terminar com sucesso.
- Nenhum erro de parse ou referência de recurso pode permanecer.
- Testes manuais devem ser registrados quando a alteração afetar controles, UI, persistência ou equilíbrio.
- Não declarar estabilidade completa com base apenas em importação ou smoke test.
