# Godot MCP Android Bridge Prototype 0.1.0

## Objetivo

Criar uma integração separada para o editor Godot executado diretamente no Android. Esta implementação NÃO altera o jogo, suas cenas ou scripts. O plugin fica isolado em `addons/godot_mcp_android/` e deve ser habilitado manualmente.

## Pesquisa técnica e decisão

O plugin upstream `AAAYNMMM/godot-mcp-chatgpt` v0.5.0 declara como plataforma primária Windows x64 e foi validado com Godot 4.7.2 Standard x64. Sua arquitetura usa o cliente oficial OpenAI Secure MCP Tunnel e um servidor MCP HTTP hospedado dentro do Godot. Não é correto copiar o executável Windows para Android nem presumir compatibilidade do túnel.

Referências:
- Upstream: https://github.com/AAAYNMMM/godot-mcp-chatgpt
- Status e plataforma validada: https://github.com/AAAYNMMM/godot-mcp-chatgpt/blob/main/docs/PROGRESS.md
- Quick Start: https://github.com/AAAYNMMM/godot-mcp-chatgpt/blob/main/docs/QUICKSTART.md
- Godot Android Editor 4.7: https://docs.godotengine.org/en/4.7/tutorials/editor/using_the_android_editor.html

O editor Android suporta desenvolvimento de projetos e plugins GDScript, mas o suporte a GDExtension depende de binários Android fornecidos pelo autor. Por isso, o protótipo começa em GDScript puro e TCP loopback.

## Arquitetura proposta

```
ChatGPT
   |
MCP adapter no Termux (a implementar)
   |
TCP loopback 127.0.0.1:18765
   |
Godot MCP Android Bridge (este addon)
   |
Editor Godot / projeto aberto
```

O addon não implementa o protocolo MCP nem o Secure MCP Tunnel. Ele é apenas a ponte local inicial. O adaptador MCP no Termux será uma etapa separada, usando a infraestrutura Termux já existente do usuário.

## Estado da versão 0.1.0

Implementado como protótipo de leitura:
- Servidor TCP limitado a 127.0.0.1:18765.
- Token aleatório por sessão, exibido no painel do plugin.
- `ping` para confirmar comunicação.
- `project_info` para ler informações básicas do projeto.
- `list_files` para listar arquivos permitidos em `res://`.
- `read_file` para ler arquivos de texto permitidos.
- Limites de tamanho de pedido/arquivo e profundidade de listagem.
- Sem escrita, exclusão, execução de comandos shell ou acesso fora do projeto.

## Protocolo local provisório

Uma linha JSON UTF-8 por conexão TCP. Exemplo:

```json
{"token":"TOKEN_EXIBIDO_NO_PAINEL","method":"ping"}
```

Métodos permitidos:
- `ping`
- `project_info`
- `list_files` com `path` opcional (padrão `res://`)
- `read_file` com `path`

O servidor responde com um objeto JSON em uma linha e encerra a conexão.

## Instalação isolada

1. Faça backup do projeto antes de qualquer teste.
2. Copie a pasta `addons/godot_mcp_android/` para o projeto de teste.
3. No Godot, abra Projeto > Configurações do Projeto > Plugins.
4. Habilite **Godot MCP Android Bridge**.
5. Confira o painel inferior **MCP Android**. Ele deve mostrar o endereço local e o token da sessão.
6. Não compartilhe o token. Ele muda quando o editor é reiniciado.

## Limitações e validação pendente

- Ainda não foi executado no dispositivo Android real.
- Ainda não há adaptador MCP para Termux conectado a esta porta.
- Ainda não há conexão com o ChatGPT.
- A comunicação entre processos Android via loopback precisa ser testada no aparelho.
- A compatibilidade de API/GDScript precisa ser confirmada abrindo o projeto no Godot 4.7.2.
- O servidor é somente leitura. Edição, execução de jogo, screenshots e testes ficam bloqueados até uma etapa posterior com permissões explícitas e controles de segurança.

## Critério de conclusão da primeira etapa

A primeira etapa só será considerada validada quando:
1. O plugin habilitar sem erro no Godot Android 4.7.2.
2. O painel MCP Android aparecer.
3. Um cliente local no Termux conseguir conectar a 127.0.0.1:18765.
4. `ping`, `project_info` e `list_files` responderem corretamente.
5. Nenhum arquivo do jogo for alterado pelo teste.


## Teste pelo Termux

Depois de habilitar o addon no Godot e copiar o token pelo botão do painel:

1. Coloque o script `tools/godot_mcp_android/test_bridge.py` em uma pasta acessível ao Termux.
2. Defina o token na sessão atual do Termux:
   `export GODOT_MCP_TOKEN='cole_o_token_aqui'`
3. Execute:
   `python test_bridge.py ping`
4. Depois:
   `python test_bridge.py project_info`
   `python test_bridge.py list_files`
   `python test_bridge.py read_file --path res://project.godot`

Se o Termux não tiver Python, instale-o com `pkg install python`. O teste usa somente a biblioteca padrão do Python e não instala dependências externas.

A conexão entre aplicativos Android via loopback pode depender das permissões e políticas de rede da versão do Android/editor. Se a conexão falhar, não altere o endereço para `0.0.0.0`: mantenha a ponte restrita ao loopback e investigue primeiro a permissão/rede local.


## Adaptador MCP para Termux (etapa seguinte)

Foi adicionado o arquivo `tools/godot_mcp_android/mcp_server.py`, que registra quatro ferramentas MCP somente de leitura:
- `godot_ping`
- `godot_project_info`
- `godot_list_files`
- `godot_read_file`

Dependência: `mcp` (SDK oficial Python). Instalação no Termux:
```bash
python -m pip install -r tools/godot_mcp_android/requirements-mcp.txt
```

Configurar `GODOT_MCP_TOKEN` com o token atual exibido no painel do Godot e iniciar:
```bash
python tools/godot_mcp_android/mcp_server.py
```

O adaptador escuta somente em `127.0.0.1:3001` e usa Streamable HTTP em `/mcp`. Não exponha essa porta por Cloudflare ou outro túnel ainda: a camada de autenticação HTTP externa e a integração com o host ChatGPT ainda precisam ser configuradas e testadas. O token do Godot autentica a conexão local entre o adaptador e o editor, não protege por si só o endpoint HTTP do adaptador.
