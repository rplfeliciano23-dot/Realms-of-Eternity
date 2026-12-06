# Mapa-múndi — Realms of Eternity

> **Estado:** Etapa 1 em construção — a primeira floresta (Floresta da Travessia),
> a tela de mapa-múndi (tecla **M**) e a primeira masmorra escondida.
> Este documento é o desenho oficial do mundo: nomes, ligações e regras de
> viagem definidos aqui são os que o código, a arte e o save devem usar.
> Fonte de verdade do projeto: `VISAO-GERAL.md` (secções 2, 3 e 15);
> estilo visual: `docs/visual_identity.md`; origens das raças em
> `scripts/autoload/game_state.gd`.

---

## Regras do usuário (não negociáveis)

Estas regras foram definidas pelo Rubens e não mudam sem decisão dele:

1. **As estradas ligam todas as cidades entre si — EXCETO o Refúgio Élfico.**
   O Refúgio Élfico é escondido na floresta, não tem estrada, e só se chega
   a ele atravessando a mata.
2. **Viajar de uma cidade a outra exige atravessar uma floresta inteira ou
   ruínas.** Não há atalhos por campo aberto: cada perna da viagem passa
   por mata fechada ou por ruínas antigas.
3. **Há masmorras escondidas nas florestas e nas ruínas, e há cavernas.**
   Masmorras não aparecem no mapa-múndi até serem descobertas.
4. **Cada lugar tem identidade visual própria**, no estilo aprovado:
   desenho 2D artesanal, fantasia natural, aquarela com contorno de tinta
   (ver `docs/visual_identity.md`). Nenhuma cidade é cópia de outra.

---

## 1. Visão geral do mapa-múndi

O mundo de Realms of Eternity é um continente único, desenhado como um
anel de regiões habitadas separadas por natureza selvagem. No centro-sul
fica o **Vale do Rio Dourado**, terra dos humanos; a norte dele estende-se
a grande floresta élfica; a leste erguem-se os montes dos anões; a oeste
espalham-se os pântanos dos ogros; e a noroeste, além do Bosque Uivante,
fica o território dos homens-lobo.

O mapa-múndi não é um mapa de estradas: é um mapa de **regiões ligadas por
travessias**. Cada região é uma ilha de civilização; entre duas regiões há
sempre uma floresta inteira ou um campo de ruínas a atravessar a pé. É
essa travessia — e não a estrada — que define a viagem no jogo.

```
                    [Território dos Lobos]
                     Bosque Uivante
                          |
   [Terras dos Ogros] ——— [Cidade dos Anões]
    Pântano de Ghorruk    Montes de Pedraferro
          |                       |
          |   Floresta de Névoa Cinzenta
          |                       |
   [Cidade Humana] ——— Floresta da Travessia ——— [Refúgio Élfico]
    Vale do Rio Dourado      (sem estrada)      Floresta de Eldara
```

**Como as regiões se ligam (resumo):**

| De | Para | Travessia obrigatória |
|----|------|------------------------|
| Cidade Humana | Refúgio Élfico | Floresta da Travessia (trilha, sem estrada) |
| Cidade Humana | Cidade dos Anões | Floresta de Névoa Cinzenta |
| Cidade Humana | Terras dos Ogros | Ruínas de Aeloria |
| Cidade dos Anões | Território dos Lobos | Bosque Uivante (borda leste) |
| Terras dos Ogros | Território dos Lobos | Pântano de Ghorruk |
| Cidade dos Anões | Terras dos Ogros | Estrada da Pedra (via Passo de Kar-Dûm) |

A ligação Cidade dos Anões ↔ Terras dos Ogros é a única perna em que a
travessia é feita por um passo de montanha com ruínas anãs, e não por
floresta — a exceção que confirma a regra 2: nunca há viagem direta por
campo aberto entre duas cidades.

---

## 2. As 5 regiões das 5 raças

Os nomes de **origem** abaixo são os que já existem em
`scripts/autoload/game_state.gd` (`RACES[...]["origem"]`) e não mudam.
Os nomes de **região** são os nomes do território em volta da cidade.

### 2.1 Humanos — Vale do Rio Dourado

- **Cidade principal:** Cidade Humana (origem: `"Cidade Humana"`).
- **Região:** Vale do Rio Dourado — planície fértil cortada por um rio
  lento, campos de trigo, moinhos e aldeias de telhado de terracota.
- **Identidade visual:** paleta quente — terracota `#c96a4a`, reboco
  creme, calçada bege `#a89a7d`, verdes sálvia nas árvores, dourado do
  pão e da palha. Arquitetura de pedra e madeira, casas com telhado
  inclinado, muralha baixa de pedra `#5a5148`, praça com fonte e
  mercado. Vegetação de carvalhos dispersos e sebes. Clima temperado:
  manhãs quentes, chuva mansa na primavera.
- **Cultura:** povo de comerciantes, ferreiros e agricultores. A cidade
  vive do mercado e da feira da manhã; guildas de ofício organizam o
  trabalho e a palavra dada vale como contrato. Humanos recebem bem
  viajantes — e cobram bem por isso.
- **O que a distingue:** é a única cidade aberta e murada ao mesmo
  tempo — praça, mercado e feira, a porta de entrada do mundo para
  quem chega de fora. É o centro comercial do continente.

### 2.2 Elfos — Floresta de Eldara

- **Cidade principal:** Refúgio Élfico (origem: `"Refúgio Élfico"`).
- **Região:** Floresta de Eldara — mata antiga e profunda, de copas
  altas que filtram a luz em verde e dourado. A Floresta da Travessia
  (secção 4.1) é a sua orla sul, a porta de entrada para quem vem da
  Cidade Humana.
- **Identidade visual:** paleta de mata profunda — `#2e4a2f`, musgo
  `#35592f`, folhagem `#3f6b35` / `#4a7a3f`, dourado de pergaminho
  `#d7b36a`. Arquitetura integrada às árvores: moradias de madeira
  clara suspensas ou encostadas aos troncos, pontes de corda, a Árvore
  Anciã no centro, Biblioteca das Folhas e Oficina de Arcos. Vegetação
  densa, cogumelos luminosos, clareiras de lua. Clima húmido e suave,
  com neblina ao amanhecer e noites de lua claras.
- **Cultura:** povo antigo, paciente e ligado à mata. Nada se constrói
  cortando árvores — constrói-se com elas. O conhecimento vive na
  Biblioteca das Folhas e na memória dos anciãos; um elfo pode passar
  uma tarde inteira a ouvir o vento nas copas e chamar a isso trabalho.
- **O que a distingue:** é a única cidade sem estrada, sem muralha e
  sem praça — escondida na floresta, invisível para quem não sabe o
  caminho. É o único lugar do mundo onde a arquitetura é parte da
  floresta, e não uma coisa posta sobre ela.

### 2.3 Anões — Montes de Pedraferro

- **Cidade principal:** Cidade dos Anões (origem: `"Cidade dos Anões"`).
- **Região:** Montes de Pedraferro — cordilheira cinzenta e íngreme a
  leste, com picos nevados, vales de pedra e veios de ferro e cristal
  à vista nas encostas.
- **Identidade visual:** paleta de pedra e fogo — cinzento-pedra
  `#8d8578`, ferro `#c07a3a`, dourado da forja, vermelho-escuro do
  carvão aceso, madeira escura `#4a3520`. Arquitetura escavada e
  construída em pedra maciça: portais em arco, salões com pilares,
  chaminés de forja, pontes de pedra sobre desfiladeiros. Vegetação
  escassa: pinheiros retorcidos, líquen e musgo de pedra. Clima frio e
  seco, vento constante, neve nos picos o ano inteiro.
- **Cultura:** povo de ferreiros, mineiros e engenheiros. O valor de um
  anão mede-se pela obra das suas mãos: uma espada, uma ponte, um
  túnel que dura séculos. Desconfiam de promessas rápidas e honram
  dívidas antigas até ao fim.
- **O que a distingue:** é a única cidade construída para dentro da
  montanha — metade dela é subterrânea — e a única onde o fogo da
  forja nunca se apaga. É o centro da metalurgia e da pedra do mundo.

### 2.4 Ogros — Pântano de Ghorruk

- **Cidade principal:** Terras dos Ogros (origem: `"Terras dos Ogros"`).
- **Região:** Pântano de Ghorruk — terras baixas e alagadiças a oeste,
  de águas paradas, juncos altos, névoa densa e árvores de raízes
  expostas.
- **Identidade visual:** paleta de pântano — verdes escuros e
  amarelados, castanhos de lama, cinzento de névoa, toques de cogumelo
  `#b04a3a`. Arquitetura de troncos, palha e osso: cabanas sobre
  estacas, pontes de madeira podre, totens esculpidos, fogueiras
  sempre acesas contra a humidade. Vegetação de juncos, nenúfares e
  árvores retorcidas. Clima húmido e pesado, névoa quase permanente,
  chuvas fortes no outono.
- **Cultura:** povo de clãs, caçadores e criadores de porcos-do-mato.
  A força manda, mas a lealdade ao clã manda mais: um ogro pode
  desafiar o chefe numa luta e, no dia seguinte, morrer por ele.
  Cozinham em panelas enormes e contam histórias à volta do fogo.
- **O que a distingue:** é a única região sem cidade murada nem
  praça — um conjunto de aldeias de clã ligadas por trilhas de
  estacas sobre o pântano — e a única onde a hospitalidade se mede
  pela quantidade de comida posta na mesa. É o lugar mais selvagem
  do mundo habitado.

### 2.5 Homens-lobo — Bosque Uivante

- **Cidade principal:** Território dos Lobos (origem:
  `"Território dos Lobos"`).
- **Região:** Bosque Uivante — floresta fria de pinheiros altos a
  noroeste, de sombras compridas, uivos ao entardecer e trilhas de
  caça marcadas com pedras e ossos.
- **Identidade visual:** paleta fria e azulada — verdes escuros de
  pinheiro, cinzento-azulado de neve e pedra, madeira escura, toques
  de vermelho nas bandeiras e nas peles. Arquitetura de troncos e
  pedra: cabanas compridas com telhado de tábuas, paliçada de troncos
  pontudos, círculo de pedras para as assembleias da matilha.
  Vegetação de pinheiros, arbustos de bagas e musgo. Clima frio, com
  neve no inverno e noites longas; a lua cheia ilumina o bosque
  inteiro.
- **Cultura:** povo de matilhas, caçadores e guardiões de fronteira.
  Vivem pelo código da matilha: caçar juntos, proteger os mais
  fracos, nunca abandonar um ferido na trilha. Desconfiam de
  estranhos, mas uma vez aceite na matilha, o viajante é tratado
  como um dos seus.
- **O que a distingue:** é a única região onde a fronteira entre povo
  e natureza selvagem não existe — os homens-lobo são a floresta, e a
  floresta é deles. É o lugar mais perigoso para quem viaja sozinho
  à noite, e o mais leal para quem viaja com a matilha.

---

## 3. A rede de estradas e as rotas de floresta/ruínas

### 3.1 Regra das estradas

- **Estradas de terra ligam todas as cidades entre si, exceto o
  Refúgio Élfico.** O grafo de estradas inclui: Cidade Humana,
  Cidade dos Anões, Terras dos Ogros e Território dos Lobos.
- **O Refúgio Élfico não tem estrada.** Nenhuma estrada leva até ele,
  nenhuma estrada sai dele. Quem quer chegar ao Refúgio tem de
  atravessar a Floresta da Travessia a pé, por trilha, e encontrar a
  Trilha de Saída do Refúgio. É assim por decisão dos elfos: o
  isolamento é a muralha deles.
- **Estrada não é atalho seguro.** Cada estrada entre duas cidades
  atravessa uma floresta inteira ou ruínas (regra 2). A estrada é um
  caminho marcado e um pouco mais rápido do que andar pela mata
  fechada — mas a travessia continua a ser uma viagem, com clima,
  noite, encontros e gasto de tempo de jogo.

### 3.2 As estradas (nome, traçado, travessia)

| Estrada | Liga | Travessia obrigatória |
|---|---|---|
| Estrada do Rio | Cidade Humana ↔ Terras dos Ogros | Ruínas de Aeloria (secção 4.2) |
| Estrada da Névoa | Cidade Humana ↔ Cidade dos Anões | Floresta de Névoa Cinzenta (secção 4.1) |
| Estrada da Pedra | Cidade dos Anões ↔ Terras dos Ogros | Passo de Kar-Dûm (ruínas anãs) |
| Estrada do Norte | Cidade dos Anões ↔ Território dos Lobos | Borda leste do Bosque Uivante |
| Estrada do Pântano | Terras dos Ogros ↔ Território dos Lobos | Pântano de Ghorruk |

### 3.3 As rotas sem estrada

- **Trilha da Travessia** (Cidade Humana → Refúgio Élfico): estrada de
  terra desde o Portão da Cidade Humana até ao marco "Fim da Estrada"
  a meio da Floresta da Travessia; daí em diante, só trilha de terra
  batida até à Trilha de Saída do Refúgio Élfico. Ver secção 4.1.
- **Trilhas de caça** (Território dos Lobos): trilhas marcadas com
  pedras, sem estrada, ligando as aldeias da matilha entre si e à
  Estrada do Norte.
- **Trilhas de estacas** (Terras dos Ogros): passarelas de madeira
  sobre o pântano, ligando as aldeias de clã; não são estradas e não
  aparecem no mapa-múndi até serem descobertas.

---

## 4. Florestas, ruínas, masmorras e cavernas

### 4.1 As florestas

**Floresta da Travessia** — a primeira floresta, já em construção
(Etapa 1).

- **Onde fica:** entre o Portão da Cidade Humana (sul) e a Trilha de
  Saída do Refúgio Élfico (norte). É a orla sul da Floresta de Eldara.
- **Tamanho do mapa:** 2560×1920.
- **Estrutura da travessia:** a estrada de terra entra pelo sul e
  **TERMINA a meio da floresta (y=1150)** no marco **"Fim da Estrada"**
  — daí em diante só há trilha até ao Refúgio. A estrada acabar a
  meio é o coração do desenho: marca o ponto onde a civilização
  humana termina e a mata élfica começa.
- **Carácter:** floresta de transição — ao sul, carvalhos e clareiras
  parecidas com o vale humano; ao norte, a mata fecha-se, fica mais
  escura, mais húmida, com musgo e cogumelos, e as árvores crescem
  mais altas. É uma floresta de fronteira: segura de dia perto da
  estrada, incerta à noite e fora da trilha.
- **Nomes de lugar no save** (exatos, usados pelo código):
  `"Floresta da Travessia"`, `"Fim da Estrada"`,
  `"Entrada da Masmorra Escondida"`, `"Sala da Masmorra Escondida"`.
- **Masmorra escondida:** a entrada fica **fora da trilha, a oeste,
  em (450, 700)**. Tem uma primeira sala interior
  ("Sala da Masmorra Escondida"). Não aparece no mapa-múndi até ser
  descoberta (secção 5).

**Floresta de Névoa Cinzenta** — entre a Cidade Humana e a Cidade dos
Anões.

- Carácter: floresta fria e silenciosa, de névoa baixa permanente,
  faias cinzentas e chão de folhas molhadas. A Estrada da Névoa
  atravessa-a em linha reta, mas a névoa engole o som e a visibilidade
  cai ao entardecer. Dizem os viajantes que a névoa esconde ruínas
  (ver Ruínas de Aeloria, secção 4.2) e que quem sai da estrada não
  volta pelo mesmo caminho.

**Bosque Uivante** — o território dos homens-lobo (secção 2.5).

- Carácter: floresta de pinheiros altos e sombras compridas, uivos ao
  entardecer, trilhas de caça marcadas com pedras. É floresta e
  território ao mesmo tempo: atravessá-la sem a permissão da matilha
  é arriscado; atravessá-la com um lobo como guia é a viagem mais
  segura do mundo. Esconde uma masmorra (secção 4.3).

Outras florestas ficam para etapas futuras: a mata espinhosa na
fronteira do Pântano de Ghorruk e os bosques de bétula a norte do
Vale do Rio Dourado.

### 4.2 As ruínas planeadas

**Ruínas de Aeloria** — a cidade caída.

- **Onde ficam:** na Estrada do Rio, entre a Cidade Humana e as Terras
  dos Ogros, no meio da mata.
- **História curta:** Aeloria foi uma cidade de humanos e elfos, um
  porto de troca entre o vale e a floresta, destruída há três séculos
  por uma guerra que ninguém lembra ao certo — os humanos dizem que
  foi um cerco, os elfos dizem que foi a própria floresta a
  reclamá-la. Hoje restam arcos partidos, uma praça tomada pelo
  mato e um templo sem teto. Os viajantes atravessam-na de dia; à
  noite, ninguém fica.
- **Papel no jogo:** é a travessia obrigatória da Estrada do Rio e o
  primeiro campo de ruínas do jogador. Esconde uma masmorra
  (secção 4.3).

**Ruínas de Kar-Dûm** — a fortaleza anã abandonada.

- **Onde ficam:** no Passo de Kar-Dûm, na Estrada da Pedra entre a
  Cidade dos Anões e as Terras dos Ogros.
- **História curta:** Kar-Dûm foi a primeira fortaleza dos anões fora
  dos Montes de Pedraferro, escavada para guardar o passo e o veio
  de ferro que corria por baixo dele. Foi abandonada quando o veio
  secou e a água subiu pelas galerias mais fundas; os anões selaram
  os portões e nunca voltaram. As galerias alagadas ainda guardam
  ferramentas, forjas frias e — dizem os mineiros — coisas que não
  deviam ter sido escavadas.
- **Papel no jogo:** travessia obrigatória da Estrada da Pedra e
  porta de entrada para o sistema de cavernas (secção 4.4).

### 4.3 As masmorras escondidas

Regra geral: **masmorras não aparecem no mapa-múndi nem no diário até
serem descobertas** (secção 5). Cada masmorra tem uma entrada fora dos
caminhos marcados e pelo menos uma sala interior.

| Masmorra | Onde se esconde | Estado |
|---|---|---|
| **Masmorra da Travessia** | Floresta da Travessia, fora da trilha, a oeste, em **(450, 700)**; primeira sala: "Sala da Masmorra Escondida" | Em construção (Etapa 1) |
| **Cripta de Aeloria** | Nas Ruínas de Aeloria, por baixo do templo sem teto | Planeada (Etapa 4) |
| **Toca do Alfa** | No Bosque Uivante, numa gruta atrás de uma cascata | Planeada (Etapa 5) |
| **Galerias de Kar-Dûm** | Nas Ruínas de Kar-Dûm, nas galerias alagadas | Planeada (Etapa 5) |

A Masmorra da Travessia é o modelo para todas as outras: entrada
escondida fora da trilha, descoberta por exploração (não por marcador
no mapa), primeira sala interior jogável, e progressão para salas
mais fundas nas etapas seguintes.

### 4.4 As cavernas planeadas

Cavernas são lugares naturais (não construídos como as masmorras) e
servem para coleta, abrigo e passagem — algumas ligam duas regiões
por baixo da terra.

| Caverna | Onde | Papel |
|---|---|---|
| **Caverna do Eco** | Encosta sul dos Montes de Pedraferro | Abrigo e coleta de pedra e ferro; o eco repete os sons — os anões dizem que a montanha escuta |
| **Gruta dos Cristais** | Pântano de Ghorruk, margem oeste | Coleta de cristal; luz azulada natural; lugar sagrado para os ogros, que deixam oferendas à entrada |
| **Caverna da Boca de Pedra** | Passo de Kar-Dûm, por baixo das Ruínas de Kar-Dûm | Passagem subterrânea alternativa entre a Cidade dos Anões e as Terras dos Ogros; escura, estreita, com água até ao joelho |

---

## 5. Regras de viagem e descoberta

### 5.1 Como se viaja

1. **A pé, de mapa em mapa.** Não há viagem rápida no início do jogo.
   O jogador atravessa os mapas fisicamente: sai pelo Portão da
   Cidade Humana, entra na Floresta da Travessia, atravessa-a e chega
   à Trilha de Saída do Refúgio Élfico.
2. **O mapa-múndi (tecla M)** mostra o mundo e permite ver as regiões
   e as ligações — mas não teleporta o jogador. É um mapa de
   orientação e de registo, não um menu de viagem rápida.
3. **O tempo passa durante a viagem.** O relógio do mundo
   (1 segundo real = 1 minuto de jogo) continua a andar nas
   travessias; a noite cai na floresta, o clima muda, e os NPCs
   seguem as suas rotinas nas cidades. Viajar à noite é mais
   perigoso do que viajar de dia.
4. **Viagem rápida (futuro, não na Etapa 1):** só entre cidades já
   visitadas e ligadas por estrada, e só depois de a rota ter sido
   percorrida a pé pelo menos uma vez. O Refúgio Élfico nunca entra
   na viagem rápida — chega-se lá sempre a pé, pela mata.

### 5.2 Como se descobre um lugar

- **Entrar no lugar é descobri-lo.** Ao pisar um lugar novo, o jogo
  regista a visita (`GameState.record_visit`) e o lugar passa a
  constar no diário (J) e no mapa-múndi (M) — é a regra já usada
  para a Cidade Humana e o Refúgio Élfico.
- **Lugares escondidos exigem exploração.** Masmorras, cavernas e
  trilhas secundárias só são descobertas quando o jogador encontra
  fisicamente a entrada — sair da trilha, investigar um marco,
  seguir um rumor de NPC. Nenhum marcador no mapa revela uma entrada
  escondida antes de ela ser encontrada.
- **Rumores ajudam, mas não revelam.** NPCs podem falar de lugares
  ("dizem que há uma entrada a oeste da trilha...") — o rumor marca
  o lugar no mapa-múndi com "?", mas não mostra o caminho nem a
  entrada exata.

### 5.3 Descoberto vs. "?" no mapa-múndi

| Estado | O que o mapa-múndi mostra |
|---|---|
| **Descoberto** (visitado) | Nome, ícone e posição exatos; a região aparece com as suas cores; as estradas e trilhas para lá aparecem desenhadas |
| **Ouvido falar** (rumor de NPC ou evento) | Nome com **"?"** e posição aproximada (o marcador fica desfocado / numa zona, não no ponto exato) |
| **Não descoberto** | Nada — o lugar fica **oculto**: a região aparece como mata, montanha ou névoa sem nome, sem marcador e sem estrada desenhada |

Regras de detalhe:

- As **cidades de origem** (Cidade Humana e Refúgio Élfico) começam
  descobertas para o personagem que nasce nelas — e só para ele.
  Um humano não nasce a saber onde fica o Refúgio; um elfo não nasce
  a saber onde fica a Cidade Humana.
- As **estradas** só aparecem desenhadas entre duas cidades quando
  ambas já foram descobertas. Uma estrada para uma cidade
  desconhecida não aparece.
- A **Floresta da Travessia** aparece no mapa-múndi como mata sem
  nome até à primeira travessia; depois dela, aparece com o nome.
- A **entrada da masmorra** nunca aparece no mapa-múndi — nem como
  "?". Só o diário regista a descoberta, depois de o jogador entrar
  nela.

---

## 6. Ordem das próximas etapas

Cada etapa entrega um mundo jogável: nada de mapas decorativos sem
código, sem save e sem teste de execução (ver `docs/roadmap.md`,
"Critério de qualidade").

### Etapa 1 — A primeira travessia (em construção)

- Floresta da Travessia (2560×1920), Portão da Cidade Humana (sul) →
  Trilha de Saída do Refúgio Élfico (norte); estrada de terra até ao
  marco "Fim da Estrada" (y=1150), trilha daí em diante.
- Entrada da masmorra escondida em (450, 700) + primeira sala interior.
- Tela de mapa-múndi (tecla M) com descoberto vs. "?".
- **Porquê primeiro:** é a ligação que falta entre os dois mapas que
  já existem. Sem ela, o mundo são duas ilhas; com ela, é um mundo.

### Etapa 2 — A floresta vive

- Nós de coleta, criaturas e eventos locais na Floresta da Travessia;
  encontros na trilha; abrigo e perigo à noite.
- Salas mais fundas da Masmorra da Travessia.
- **Porquê a seguir:** a travessia existe, mas ainda é um corredor
  vazio. Esta etapa faz dela um lugar onde vale a pena parar — e
  onde é preciso ter cuidado.

### Etapa 3 — A segunda travessia

- Floresta de Névoa Cinzenta + Estrada da Névoa até à Cidade dos
  Anões (a cidade em si pode começar como um mapa pequeno — praça,
  forja e moradias — e crescer nas etapas seguintes).
- Caverna do Eco na encosta dos Montes de Pedraferro.
- **Porquê a seguir:** abre a terceira raça e a terceira região, e
  prova que o modelo de "floresta de travessia + cidade" se repete
  sem copiar a primeira.

### Etapa 4 — As ruínas

- Ruínas de Aeloria + Estrada do Rio até às Terras dos Ogros
  (primeira aldeia de clã).
- Cripta de Aeloria (segunda masmorra escondida).
- **Porquê a seguir:** as ruínas são o segundo tipo de travessia
  (regra 2) e a primeira região sem cidade murada — testam que o
  mundo não é só "floresta + cidade".

### Etapa 5 — O norte selvagem

- Bosque Uivante + Território dos Lobos; Toca do Alfa (masmorra);
  Ruínas de Kar-Dûm e Galerias de Kar-Dûm; Caverna da Boca de Pedra;
  Gruta dos Cristais no Pântano de Ghorruk.
- **Porquê por último:** fecha o anel do mapa-múndi — as cinco
  regiões ligadas — e completa o conjunto de tipos de lugar
  (floresta, ruínas, masmorra, caverna). A partir daqui, o trabalho
  é aprofundar (combate, guildas, Diretor de Mundo), não alargar.

---

## 7. Nomes de lugar no save (referência rápida)

Nomes exatos a usar em `record_visit` e no diário. Não inventar
variantes — o diário, o mapa-múndi e as reações a legados comparam
estas cadeias exatas.

| Lugar | Nome no save |
|---|---|
| Cidade Humana | `Cidade Humana` |
| Refúgio Élfico | `Refúgio Élfico` |
| Cidade dos Anões | `Cidade dos Anões` |
| Terras dos Ogros | `Terras dos Ogros` |
| Território dos Lobos | `Território dos Lobos` |
| Floresta da Travessia | `Floresta da Travessia` |
| Marco do fim da estrada | `Fim da Estrada` |
| Entrada da masmorra | `Entrada da Masmorra Escondida` |
| Primeira sala da masmorra | `Sala da Masmorra Escondida` |

Novos lugares seguem a mesma convenção: nome próprio em pt-BR, sem
abreviaturas, registado aqui antes de ser usado no código.
