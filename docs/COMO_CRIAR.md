# Como criar junto: guia do jogo "Carta para a Princesa"

Este guia ensina a mudar o jogo **sem precisar programar**. Quase tudo o que é
texto, história, posição de guarda ou cor do céu fica em arquivos `.json` na
pasta `dados/`. Você edita, salva, aperta **F5** na Godot e já vê o resultado.

---

## 0. Antes de começar

1. Abra a Godot 4.7, clique em **Importar** e escolha o arquivo `project.godot`.
2. Aperte **F5** para jogar.
3. Para editar um `.json`, abra o arquivo direto na Godot (painel *Sistema de
   Arquivos* → `dados/`) ou em qualquer editor de texto (VS Code, Bloco de Notas).

### As 3 regras de ouro do JSON

JSON é bem chato com pontuação. Quase todo erro é um destes:

| Errado | Certo | Por quê |
|---|---|---|
| `"texto": "Olá",}` | `"texto": "Olá"}` | Não pode ter vírgula antes de `}` ou `]` |
| `"texto": "Ela disse "oi""` | `"texto": "Ela disse \"oi\""` | Aspas dentro do texto levam `\` antes |
| `{"a": 1 "b": 2}` | `{"a": 1, "b": 2}` | Itens da lista são separados por vírgula |

Para pular uma linha dentro de um texto, use `\n`.

Se você quebrar um arquivo, o jogo avisa no painel **Saída** da Godot com a
**linha exata** do erro, por exemplo:
`Erro no arquivo res://dados/dialogos.json, linha 12: ...`

### Marcadores

Em qualquer texto você pode usar estes marcadores, que o jogo troca sozinho:

| Marcador | Vira |
|---|---|
| `{protagonista}` | nome do protagonista (Zaion) |
| `{rei}` | nome do rei (Rei Aldemar) |
| `{princesa}` | nome da princesa (Aurora) |
| `{reino}` | nome do reino (Valdoro) |
| `{vila}` | nome do bairro pobre (Vila Baixa) |
| `{capturas}` | quantas vezes o jogador foi pego |

---

## 1. Mudar nomes e regras: `dados/config.json`

```json
"nomes": {
	"protagonista": "Zaion",
	"rei": "Rei Aldemar",
	"princesa": "Aurora",
	"reino": "Valdoro",
	"vila": "Vila Baixa"
}
```

Troque os nomes e eles mudam **em todos os diálogos e na carta**.

Outras coisas que dá para ajustar aqui:

| Seção | Chave | O que faz |
|---|---|---|
| `tempo` | `hora_inicial` | Hora em que o jogo começa (17.2 = 17h12) |
| `tempo` | `minutos_reais_por_dia` | Quanto dura um dia inteiro, em minutos reais |
| `tempo` | `hora_apos_abertura` | Hora em que a furtividade começa, depois da cutscene (18.4 = 18h24) |
| `jogador` | `velocidade_*` | Velocidade andando, correndo e agachado |
| `jogador` | `altura_pulo` | Altura máxima do pulo, em metros (segurando o botão) |
| `jogador` | `barulho_do_pulo` | Até quantos metros os guardas ouvem o baque da aterrissagem |
| `guardas` | `alcance_visao_dia` / `_noite` | Até onde os guardas enxergam (em metros) |
| `guardas` | `angulo_visao` | Largura do cone de visão, em graus |
| `guardas` | `segundos_para_detectar` | Tempo de exposição até o guarda ter certeza |
| `camera` | `efeito_maquete` | Força do desfoque de miniatura (0 = desligado, 0.15 = forte) |

> **Teste rápido:** coloque `"hora_inicial": 21.0` para começar já de noite.

---

## 2. Escrever diálogos: `dados/dialogos.json`

Cada conversa tem um **nome** (o "id") e uma lista de falas:

```json
"dona_ana": [
	{ "quem": "Dona Ana", "texto": "Boa tarde, {protagonista}." },
	{ "quem": "Dona Ana", "texto": "Dizem que o muro oeste tem uma rachadura..." }
]
```

- `"quem"`: nome que aparece na etiqueta. Use `""` para narração.
- `"texto"`: o que é dito.

### Escolhas do jogador

Uma fala pode terminar com escolhas. Cada escolha tem um **tom**, e é isso que
decide o estilo da carta de amor:

```json
{ "quem": "{princesa}", "texto": "Você chegou cedo hoje!",
  "escolhas": [
	{ "texto": "Só quando o céu está bonito assim.", "tom": "poetico", "resposta": "Que bonito!" },
	{ "texto": "S-sim...", "tom": "timido" },
	{ "texto": "Agora vou vir todo dia.", "tom": "ousado", "resposta": "Ha! Veremos." },
	{ "texto": "Eu moro aqui.", "tom": "sincero" }
  ]
}
```

- `"tom"`: `poetico`, `timido`, `ousado` ou `sincero`.
- `"resposta"` (opcional): o que a outra pessoa responde depois.
- `"requer"` / `"evita"` (opcionais): a escolha só aparece se a condição valer
  (ou não valer). Elas usam as mesmas condições da carta (seção 5). Por exemplo,
  o Jonas, no Beco, só recebe o pão se o Zaion guardou o pão no bolso:

```json
{ "texto": "Toma. É metade de um pão doce.", "requer": ["memoria:pao_no_bolso"],
  "memoria": "pao_para_jonas", "resposta": "...É doce! Isso é pão de princesa!" }
```

### Ações (eventos)

Uma fala com `"acao"` dispara algo no jogo. Pode ser um nome só ou uma lista:
`"acao": ["gesto:princesa:rir", "corar:princesa:1"]`.

Fora da cutscene ainda não há ações prontas. Novas ações são programadas em `scripts/main.gd`, na função `_ao_acao_dialogo`.

---

## 2.1 A cutscene de abertura

O jogo começa com uma cena de cinema (faixas pretas em cima e embaixo).
Zaion espera Aurora sentado na beira do poço. Ela desce escondida, de véu,
com um pão doce do palácio, e divide com ele. Os dois se sentam e conversam
enquanto o sol se põe e a lua nasce sobre o mar: o príncipe que veio pedir a
mão dela, o dia dele na vila, a primeira estrela. Ele tenta se declarar... e
as trombetas tocam: o rei desce a ladeira com três guardas, e os moradores
vêm ver. O rei humilha Zaion (um guarda o empurra de joelhos na lama),
arranca o véu de Aurora, e **a vila inteira descobre quem ela é**. Os guardas
a levam embora para a torre.

Os textos ficam em `dialogos.json`, em cinco partes:

| Diálogo | Quando aparece |
|---|---|
| `encontro_chegada` | ela chega, os dois se cumprimentam e dividem o pão (em pé) |
| `encontro_poco` | a conversa sentados no poço, com as escolhas que decidem o tom e as **memórias** da carta |
| `encontro_rei` | o rei chega: humilhação, o véu, a vila chocada e o castigo |
| `encontro_torre` | a torre de longe, com a janela acesa |
| `encontro_fim` | narração com a tela escura, antes de começar a furtividade |

A ordem dos acontecimentos (ela chegar, as trombetas, o rei descer, os
guardas levarem Aurora) fica em `scripts/cenas/cena_abertura.gd`, na função
`rodar()`.

### Dirigindo a cena pelo JSON

Dentro da cutscene, as falas aceitam ações que mexem nos personagens e na
câmera. Os atores são `protagonista`, `princesa`, `rei` e `guarda` (o rei e o
guarda só existem depois que chegam).

| Ação | O que faz |
|---|---|
| `gesto:princesa:rir` | faz um gesto (veja a lista abaixo); `gesto:princesa:` (vazio) volta ao normal |
| `corar:protagonista:1` | bochechas vermelhas, de `0` (nada) a `1` (muito) |
| `feliz:princesa:1` | olhos fechados de felicidade (^ ^); `feliz:princesa:0` abre de novo |
| `coracoes:princesa` | coraçõezinhos sobem da cabeça |
| `exclamacao:protagonista` | um "!" salta em cima da cabeça |
| `rosto:rei:malvado` | expressão: `malvado` (olhar apertado e sorrisinho torto), `bravo`, `triste` ou vazio (normal) |
| `olhar:princesa:ceu` | olha para o céu; `olhar:princesa:chao` olha para baixo; `olhar:princesa:` volta a olhar para quem fala |
| `lagrimas:princesa` | lágrimas escorrem por alguns segundos |
| `plano:dois` / `plano:perto` / `plano:castelo` | muda a câmera nesta fala |
| `plano:princesa` / `plano:protagonista` | close por cima do ombro de quem escuta |
| `plano:rei` | câmera baixa: o rei parece enorme |
| `plano:humilhacao` | por cima do ombro do rei, olhando Zaion lá embaixo |
| `plano:poco` | de frente para o poço, os dois sentados e o castelo atrás |
| `plano:ceu` | de dentro do poço, por trás dos dois: o mar e a lua nascendo |
| `plano:multidao` | aberto, por trás do rei: a princesa no meio da vila |
| `plano:manter` | não mexe a câmera (a fala continua no plano anterior) |
| `cena:pao` | Aurora tira o pão doce (ele aparece na mão dela) |
| `cena:dividir_pao` | ela parte o pão e dá metade para Zaion |
| `cena:comer:protagonista` | uma mordida, com farelos caindo (vale para `princesa` também) |
| `cena:guardar_pao:protagonista` | ele guarda a metade dele no bolso |
| `cena:multidao` | os moradores levam um susto ("!") e olham para a princesa |
| `cena:sino` | o sino do castelo toca e a tela treme |
| `cena:tirar_veu` | o véu sai num brilho e o cabelo aparece |
| `cena:empurrar` | o guarda empurra Zaion, que cai de joelhos |
| `cena:segurar_maos` | a princesa dá um passinho na direção dele |

**Gestos:** `rir`, `acenar`, `cocar_cabeca` (sem graça), `maos_juntas`,
`maos_atras`, `estender_mao`, `olhar_baixo` (tímido), `surpresa`,
`ajoelhado`, `maos_na_cintura` (arrogante), `apontar` e `bracos_cruzados`.

Os gestos **de momento** (`rir`, `acenar`, `cocar_cabeca`, `apontar`,
`estender_mao` e `surpresa`) duram poucos segundos. Depois o braço volta
sozinho para a última pose "parada" (`maos_juntas`, `bracos_cruzados`,
`maos_na_cintura`...) ou para pose nenhuma. Então o rei aponta, abaixa o braço
e volta às mãos na cintura, sem ficar congelado apontando. As durações ficam em
`DURACAO_GESTO`, no topo de `scripts/personagens/figura.gd`. Tirar um gesto
dessa lista faz ele ficar até a próxima troca.

**Sentar e levantar** são animados pela própria figura (`figura.sentado =
true/false`). O tronco inclina para a frente, as mãos procuram a beirada, o
quadril assenta e as pernas sobem devagar. Quem senta deve estar de costas
para o lugar onde vai sentar. O tempo de cada movimento fica em
`DURACAO_SENTAR` e `DURACAO_LEVANTAR` (`figura.gd`).

Nas escolhas, use `"acao_fala"` para o protagonista reagir enquanto fala a
resposta escolhida e `"acao_resposta"` para a princesa reagir à resposta:

```json
{ "texto": "D-desculpa, a culpa foi minha...", "tom": "timido",
  "acao_fala": ["gesto:protagonista:cocar_cabeca", "corar:protagonista:1"],
  "resposta": "Você ficou vermelho!",
  "acao_resposta": ["gesto:princesa:rir", "feliz:princesa:1"] }
```

Quando uma fala não escolhe um `plano`, a câmera se ajeita sozinha: mostra
quem está falando por cima do ombro de quem escuta e gira em arco de um para o
outro, sempre do mesmo lado, como nos animes. Enquanto os dois estão sentados
no poço, ela faz closes de frente em quem fala.

Quando um **morador** fala (o `"quem"` é o nome dele, como `"Dona Ana"`), a
boca dele mexe e a câmera fica onde está. Assim dá para colocar a vila
comentando a cena.

### Memórias: o que a carta vai lembrar

Uma fala ou uma escolha pode ter `"memoria"`. Quando o jogador passa por ela,
o jogo guarda aquela lembrança, e a carta pode citá-la no final:

```json
{ "texto": "Obrigado... (ele guarda a metade dele no bolso, sem comer)", "tom": "timido",
  "memoria": "pao_no_bolso",
  "resposta": "Vai guardar de novo? É a terceira vez este mês!" }
```

Também dá para marcar pelo código: `Jogo.lembrar("nome")`. Os diálogos
`final_memoria_<nome>` (por exemplo `final_memoria_pao_no_bolso`) são ditos no
final, depois da reação, se o jogador tiver aquela memória. Vale o primeiro da
lista que bater, na ordem do arquivo.

### A plateia

No `mapa.json`, um morador com `"plateia": [x, y, z]` vai até esse lugar
quando as trombetas tocam, assiste à cena e depois volta para casa.

Depois da cutscene o relógio pula para a hora de `"hora_apos_abertura"`
(em `config.json`), porque a carta foi escrita "naquela noite".

---

## 3. Criar um personagem novo: `dados/mapa.json`

Adicione uma entrada na lista `"npcs"`:

```json
{ "id": "padeiro", "nome": "Padeiro Zé", "tipo": "mercador",
  "posicao": [6, 0, 40], "rotacao": 180, "dialogo": "padeiro" }
```

E depois crie o diálogo `"padeiro"` em `dialogos.json`. Pronto: ele aparece no
jogo e fala quando o jogador aperta **E** perto dele.

**Tipos de visual prontos:** `jogador`, `guarda`, `princesa`, `princesa_capuz`,
`princesa_sem_veu`, `rei`, `idosa`, `crianca`, `mercador`, `jardineiro`,
`pescador`, `lavadeira`, `menina` e `velho`. Também há os tipos do campo e do
beco: `lavrador`, `lavradora`, `moleiro`, `pastor`, `carpinteiro`, `estivador`,
`irma`, `mae`, `mendigo` e `mendiga`. E mais crianças: `menino`, `menino_b`,
`menina_b`, `menino_pobre` e `menina_pobre`.
Para inventar um visual, copie uma linha da lista `TIPOS` no topo de
`scripts/personagens/figura.gd` e mude o que quiser. Os personagens têm estilo
anime, e cada linha aceita:

| Campo | O que muda |
|---|---|
| `roupa`, `calca`, `detalhe`, `pele`, `cabelo` | cores (formato `#RRGGBB`) |
| `olhos` | cor da íris (os olhos são desenhados com brilho e degradê) |
| `cabelo_estilo` | `"espetado"`, `"curto"`, `"longo"` ou `"coque"` |
| `chapeu` | `"elmo"`, `"capuz"` (véu estilo hijab), `"coroa"`, `"boina"`, `"palha"` ou `""` (nenhum) |
| `veu`, `veu_borda` | cores do véu e do debrum (só com `"capuz"`) |
| `vestido` | `true` para vestido longo |
| `feminino` | `true` para cílios mais marcados e queixo mais fino |
| `lenco_pescoco` | cor de um lenço no pescoço |
| `armadura`, `lanca`, `barba`, `barriga` | `true` para ligar |
| `capa` | cor de uma capa longa que balança nas costas (como a do rei) |
| `expressao` | rosto padrão: `"malvado"`, `"bravo"`, `"triste"` ou `""` (o rei e os guardas usam `"malvado"`) |
| `sem_rubor` | `true` tira as bochechas coradas (para vilões) |
| `escala` | tamanho (1 = adulto, 0.7 = criança) |
| `remendos` | `true` põe retalhos costurados na roupa (gente pobre) |
| `lenco_cabeca` | cor de um lenço amarrado na cabeça, com o nó atrás |
| `avental` | cor de um avental na frente da roupa |

Exemplo, uma ferreira de cabelo curto vermelho e olhos dourados:

```gdscript
"ferreira": {"roupa": "#5a4a3a", "calca": "#3a2a2a", "detalhe": "#c08040", "pele": "#f8d0b0", "cabelo": "#d03a30", "olhos": "#e0a020", "cabelo_estilo": "curto", "feminino": true},
```

### NPCs que fazem coisas: gesto, objeto na mão, sentado e rotina

Todo NPC do `mapa.json` aceita estes campos extras:

| Campo | Exemplo | O que faz |
|---|---|---|
| `gesto` | `"pedir"` | pose fixa (lista abaixo) |
| `segurar` | `"tigela"` | objeto na mão direita: `enxada`, `cesto`, `balde`, `vassoura`, `martelo`, `vara`, `saco`, `caixote`, `tigela`, `bebe`, `concha`, `pao` |
| `sentado` + `assento` | `true`, `0.15` | sentado; `assento` é a altura em metros (`0.15` = no chão, `0.45` = num caixote, `0.9` = borda do poço) |
| `rotina` | veja abaixo | uma lista de tarefas que ele repete o dia inteiro |

**Gestos de trabalho** (eles se mexem em ciclo): `capinar`, `colher`,
`carregar`, `martelar`, `varrer`, `mexer_panela`, `pescar`, `lavar`,
`jogar_milho`, `ninar` (bebê no colo), `pedir` (mão estendida),
`maos_dadas` e `comemorar`.

**Rotina:** cada passo diz aonde ir, o que fazer lá e por quanto tempo. Quando
a lista acaba, ele começa de novo:

```json
{ "id": "bento", "nome": "Seu Bento", "tipo": "lavrador", "posicao": [-49, 0, 38],
  "dialogo": "bento", "segurar": "enxada",
  "rotina": [
	{ "ir": [-49.2, 0, 38.3], "fazer": "capinar", "segundos": 9, "olhar": [-49.2, 0, 41] },
	{ "ir": [-46.0, 0, 38.3], "fazer": "capinar", "segundos": 9 }
  ] }
```

Num passo, `"segurar"` troca o objeto da mão (`""` larga). `"andando":
"carregar"` faz ele andar com os braços na frente, como quem leva peso. É assim
que o Seu Quirino leva sacos de farinha do moinho até a carroça. Quando você
puxa conversa, o NPC larga o trabalho e depois volta a ele.

### Crianças brincando: `"brincadeiras"`

```json
{ "tipo": "pega_pega", "centro": [-19.5, 0, 23.5], "raio": 3.0, "criancas": [
	{ "id": "duda", "nome": "Duda", "tipo": "menina_b", "dialogo": "duda" },
	{ "id": "caio", "nome": "Caio", "tipo": "menino", "dialogo": "caio" } ] }
```

| Tipo | Como é |
|---|---|
| `pega_pega` | um pega, os outros fogem de lado; quem é pego coça a cabeça e vira o pegador |
| `ciranda` | de mãos dadas, girando e trocando de sentido; de vez em quando todo mundo senta no chão rindo |
| `bola` | chutam a bola de um para o outro; `"cachorro": true` põe um vira-lata atrás da bola |

Se o Zaion chega bem perto, a criança mais próxima para e olha para ele, e aí
dá para conversar. Quando o rei aparece na cutscene, todas param de brincar.
As velocidades ficam no topo de `scripts/personagens/brincadeira.gd`.

### Animais: `"animais"`

```json
{ "tipo": "ovelha", "posicao": [-66.5, 0, 22.5], "raio": 4, "quantos": 5 }
{ "tipo": "cachorro", "posicao": [-66, 0, 27], "raio": 4, "seguir": "tiao" }
```

Tipos: `galinha`, `vaca`, `ovelha`, `porco`, `cachorro` e `gato`. Cada bicho
passeia dentro do seu círculo, para, pasta ou cisca e olha em volta. As
galinhas fogem do Zaion e as ovelhas são medrosas. O gato às vezes deita para
dormir. O cachorro abana o rabo mais rápido quando você chega perto e, com
`"seguir"`, vai atrás de um NPC. Para criar um bicho novo, copie uma função
`_montar_*` em `scripts/personagens/animal.gd`.

### Entendendo as posições `[x, y, z]`

```
			NORTE (z negativo)
   ┌───────────────────────────────┐  z = -54
   │  PALÁCIO: térreo y = 4,       │  quarto da torre em [0, 9, -49.4]
   │   andar de cima y = 9         │  porta da cozinha no lado leste (x = 10)
   │        CASTELO  (y = 4)       │
   │  muralha em z = -30 (portão   │  rachadura com entulho em x = -20
   │  trancado; pule o entulho)    │
   │      CIDADE ALTA  (y = 4)     │  z = -12
   ├───────────────────────────────┤
   │  CIDADE DO MERCADO  (y = 2)   │
   │      chafariz em [0, 2, 4]    │  z = 14
   ├───────────────────────────────┤
┌──────────┬──────────────────────────────┬─────────┐
│ CAMPOS   │    VILA BAIXA  (y = 0)        │  BECO   │
│ (fazenda)│      poço em [0, 0, 32]       │ DA MARÉ │
│ x -73    │   jogador começa em [0,0,42]  │ x 33    │  z = 48
│ a -33    │                               │ a 55    │
└──────────┴──────────────────────────────┴─────────┘
  x = -73 (oeste)    x = -32 ... x = 32          x = 55 (leste)
			SUL (z positivo)
```

- **x**: esquerda (−) / direita (+). Os andares de cima vão de −32 a 32; a
  Vila Baixa se estende dos **Campos** (−73, a fazenda) até o **Beco da Maré**
  (55, o bairro mais pobre).
- **y**: altura do chão: **0** na Vila Baixa, **2** no Mercado e **4** na Cidade Alta
- **z**: perto do castelo (−) / longe do castelo (+)

---

## 3.1 Personagens feitos no VRoid Studio: `personagens/` e `dados/modelos.json`

Os personagens principais são criados no **VRoid Studio** (gratuito) e
colocados no jogo. O jogo anima o esqueleto sozinho: andar, correr, agachar,
respirar e piscar. Cabelo e saia balançam com a física do próprio modelo.

**Passo a passo:**

1. Crie ou abra o personagem no VRoid Studio. Salve o projeto (`.vroid`) na
   pasta `personagens/` do jogo, para não perder o original.
2. Clique no ícone de **exportar** (canto superior direito) → **Exportar como VRM**.
   - Versão: **VRM 1.0**.
   - **Reduzir polígonos**: algo entre 30.000 e 50.000 deixa o jogo leve.
   - **Material/atlas de texturas**: 2048 está ótimo.
   - Preencha título e autor.
3. Salve o arquivo `.vrm` na pasta `personagens/` (exemplo: `aurora.vrm`).
4. Abra o projeto na Godot e espere alguns segundos: ela importa o modelo sozinha.
5. Em `dados/modelos.json`, diga qual tipo de personagem usa aquele arquivo:

```json
{
	"princesa": "aurora.vrm",
	"princesa_capuz": "aurora.vrm",
	"jogador": "lino.vrm"
}
```

Os tipos são os mesmos do campo `"visual"` do `mapa.json` (jogador, princesa,
princesa_capuz, guarda, idosa, crianca, mercador, jardineiro). Vários NPCs
podem usar o mesmo arquivo. Um tipo sem arquivo continua usando o boneco
simples do código, então o jogo nunca quebra enquanto você cria os modelos.

**Dicas no VRoid:**
- Cabelos e saias com "física" ligada balançam no jogo também.
- Para a princesa disfarçada (`princesa_capuz`), você pode fazer uma segunda
  versão da Aurora com o véu e exportar como `aurora_capuz.vrm`.
- Personagens muito altos ou muito baixos funcionam: o passo se ajusta ao
  tamanho das pernas.

## 4. Guardas, arbustos e lampiões: também em `dados/mapa.json`

**Guarda novo:**

```json
{ "nome": "Guarda da padaria", "espera": 2.0,
  "pontos": [[-5, 2, 6], [5, 2, 6]] }
```

Ele anda de ponto em ponto, para `espera` segundos olhando em volta e segue.
Com um ponto só, ele fica parado de sentinela.

**Arbusto** (esconderijo): adicione `[x, y, z]` na lista `"arbustos"`.
Agachado dentro de um arbusto, o jogador fica invisível para os guardas.

**Lampião**: adicione `[x, y, z]` em `"lampioes"`. À noite os lampiões
iluminam a área, e **quem estiver embaixo deles é visto de longe**.
Isso vira estratégia: o jogador evita a luz.

**Ponto de controle**: é o lugar para onde o jogador volta quando é pego.
`"rotacao"` diz para onde ele fica virado ao voltar: `180` = norte (castelo),
`0` = sul, `90` = leste, `270` = oeste.

### O caminho até a torre

Depois da cutscene, o rei manda fechar as subidas principais (função
`barricadas()` em `scripts/mundo/maquete.gd`). O caminho fica assim:

1. Vila Baixa: suba pela **rampa leste** de terra (x = 20); a do meio tem barricada.
2. Mercado: atravesse para o **oeste** e suba pela rampa de x = −20.
3. Cidade Alta: siga os arbustos até a **rachadura** do muro (x = −20) e
   **pule** o entulho (o portão principal está trancado).
4. Pátio: cruze até o lado leste do palácio, na **porta da cozinha**.
5. Palácio: passe pelo salão, suba a escada e vá até o **quarto da torre**.

Os guardas de dentro do palácio também ficam em `"guardas"`, com `y = 4` no
térreo e `y = 9` no andar de cima. Dentro do palácio também há esconderijos
atrás dos barris da cozinha e das cortinas do andar de cima.

---

## 5. A carta de amor: `dados/carta.json`

Esta é a parte mais especial: **a carta é escrita pela jornada do jogador.**
Ela junta três coisas:

1. **O tom** das escolhas (poético, tímido, ousado, sincero).
2. **As memórias**: o que foi dito no poço, como ele reagiu ao rei e os
   presentes que ganhou dos moradores (veja a seção 2.1).
3. **A jornada**: com quem ele falou, quanto tempo ficou escondido, quantas
   vezes pulou, se fugiu de guardas, se foi pego, a hora em que chegou.

A carta é escrita **na hora da entrega**, então ela lembra de tudo. No fim
aparece a lista "O que escreveu a sua carta", com o motivo de cada parágrafo
especial.

As seções são: abertura, lembrança, **a_tarde**, sentimento, **o_rei**, mundo,
jornada, **caminho**, pedido e assinatura. O jogo sorteia **um parágrafo de
cada seção**, dando preferência aos que combinam com o tom do jogador.

```json
{
	"id": "sentimento",
	"variantes": [
		{ "tons": [], "texto": "Desde então, tudo o que é bonito me lembra você." },
		{ "tons": ["ousado"], "texto": "Eu me apaixonei por você. Pronto, escrevi." },
		{ "tons": ["poetico", "timido"], "texto": "Meu coração bate como tambor de festa..." }
	]
}
```

- `"tons": []` (vazio) combina com **qualquer** jogador.
- `"tons": ["ousado"]` só costuma aparecer para quem respondeu de forma ousada.
- Um parágrafo pode ter mais de um tom.

### `requer`, `evita` e `marca`: parágrafos que lembram o que aconteceu

```json
{ "tons": [], "requer": ["memoria:pao_no_bolso"],
  "marca": "A metade do pão que ele guardou no bolso, sem comer.",
  "texto": "A metade do pão que você me deu ainda está no meu bolso." }
```

- `"requer"`: tudo na lista precisa ser verdade para o parágrafo entrar. Se
  for, ele ganha **prioridade alta**, porque fala de algo que realmente aconteceu.
- `"evita"`: se algo da lista for verdade, o parágrafo não entra.
- `"marca"`: frase curta que aparece na tela final, explicando a carta.

O que pode ir em `requer`/`evita`:

| Condição | Quando vale |
|---|---|
| `memoria:pao_no_bolso` | o jogador tem essa memória |
| `conversou:dona_ana` | falou com esse NPC (o `id` do mapa.json) durante a jornada |
| `pulos>=30` / `pulos<5` | quantas vezes pulou |
| `escondido>=60` | segundos agachado dentro de arbustos |
| `perseguicoes>=1` | vezes que um guarda saiu correndo atrás dele |
| `capturas>=2` / `capturas<1` | vezes que foi pego |
| `minutos<6` / `minutos>=18` | quanto tempo a jornada durou |
| `conversas>=5` | com quantos NPCs falou |
| `noite`, `nunca_capturado`... | as mesmas dos P.S. (tabela abaixo) |
| `noite+nunca_capturado` | o `+` junta condições (todas precisam valer) |
| `!memoria:calou` | o `!` inverte |

### Seções de fragmentos

Uma seção com `"tipo": "fragmentos"` não sorteia uma frase só: ela junta até
`"maximo"` frases que valem para esta jornada, num parágrafo. Frases com o
mesmo `"grupo"` não aparecem juntas. `"inicio"` vai na frente do parágrafo.
É assim que funcionam **a_tarde** (as lembranças do poço) e **caminho** (a
travessia até a torre).

**Quanto mais variantes você escrever, mais única fica cada carta.**
Hoje existem centenas de bilhões de combinações possíveis (o número aparece
na tela final).

### Dicas para escrever bons parágrafos

- Cada parágrafo precisa fazer sentido sozinho, porque não dá para saber qual
  vem antes ou depois.
- A seção **lembrança** pode citar a amizade e aquela tarde: o poço, o pão
  dividido, o véu, a frase que ficou pela metade quando o rei chegou.
- A seção **mundo** é onde aparece o tema da desigualdade.
- A seção **jornada** fala da travessia até o castelo ("se esta carta chegou...").

### P.S. que dependem da jornada

Em `"pos_escritos"`, cada grupo escolhe um texto cuja **condição** seja verdadeira:

| Condição | Quando vale |
|---|---|
| `nunca_capturado` | o jogador não foi pego nenhuma vez |
| `capturado_pouco` | foi pego de 1 a 3 vezes |
| `capturado_muito` | foi pego 4 vezes ou mais |
| `entardecer` / `noite` / `amanhecer` / `dia` | hora em que a carta foi entregue |
| `sempre` | sempre vale |

Você pode criar um grupo novo (por exemplo `"clima"`) com seus próprios P.S.
Os P.S. também aceitam `"requer"` e `"evita"`. Os grupos `presente_veu`,
`presente_flor`, `presente_vidro` e `recado_pedrinho` só aparecem se o jogador
conversou com a Rosa, a Lia, o Zé e o Pedrinho antes de subir. Do mesmo jeito,
`pao_do_jonas`, `sopa_do_beco` e `trigo` só aparecem se o Zaion deu o pão ao
Jonas, ajudou a Irmã Clara a servir a sopa ou carregou o cesto da Joana.
Um P.S. com `"marca"` também aparece na lista "O que escreveu a sua carta".

---

## 6. O céu: `dados/ceu.json`

O céu não tem nuvens: à noite ele fica **bem estrelado**, com a Via Láctea,
estrelas cadentes de vez em quando e, às vezes, um cometa lento de cauda
azulada. A lua é grande e fica baixa sobre o mar do sul, desenhando um
caminho de luz tremendo nas ondas.

No começo do arquivo há dois blocos para brincar:

| Campo | O que faz |
|---|---|
| `lua.direcao` | de onde vem a lua `[x, y, z]`: z positivo = sul (sobre o mar), y = altura |
| `lua.tamanho` | 1 = lua grande de anime; 0.5 = metade |
| `lua.reflexo_na_agua` | força do caminho de luz no mar (0 desliga) |
| `estrelas.via_lactea` | força da faixa de estrelas (0 desliga) |
| `estrelas.estrelas_cadentes` | chance de estrela cadente (0 desliga, 2 = o dobro) |
| `estrelas.intervalo_cadentes` | segundos entre "tentativas" de estrela cadente |
| `estrelas.intervalo_cometa` | segundos entre "tentativas" de cometa |

Depois vêm os **momentos-chave** do dia. O jogo mistura suavemente as cores de
um momento até o próximo:

```json
{ "hora": 18.2, "topo": "#2c3d98", "horizonte": "#ff7a48", "sol": "#ff8a4a", ... }
```

| Campo | O que é |
|---|---|
| `topo` / `horizonte` | cores do céu no alto e perto do horizonte |
| `sol` | cor da luz do sol (pinta a maquete inteira) |
| `energia_sol` / `energia_lua` | intensidade da luz |
| `ambiente` / `energia_ambiente` | cor e força da luz "de preenchimento" (sombras) |
| `neblina` | cor da névoa distante |
| `estrelas` | 0 = sem estrelas, 1 = céu estrelado |
| `noite` | 0 a 1: acende janelas e lampiões |
| `brilho_montanhas` | luz quente nas ilhas distantes do horizonte |
| `nevoa_volumetrica` | névoa onde aparecem os raios de sol e o brilho dos lampiões (0.005 leve, 0.03 densa) |

> **Experimente:** mude o `horizonte` das 18.2 para `"#ff3a8a"` e veja um pôr
> do sol rosa. Ou mude `lua.direcao` para `[0.6, 0.2, 1.0]` e veja a lua nascer
> do outro lado do mar. Se a tela ficar "lavada" de luz, diminua `nevoa_volumetrica`. Para escolher cores, use o seletor de cores da própria Godot ou
> qualquer site de "color picker".

---

## 7. Textos da interface: `dados/textos.json`

Título, objetivos, dicas, frases dos guardas quando pegam o jogador e o texto
final. Em `"capturado"` existe uma **lista**, e o jogo sorteia uma frase dela.

---

## 8. Indo além (com um pouco de código)

| Quero... | Arquivo |
|---|---|
| Construir casas, torres e objetos novos | `scripts/mundo/maquete.gd` (use `casa()`, `torre()`, `arvore()`, `caixa()`, `cerca()`, `plantacao()`) |
| Mexer na fazenda (moinho, celeiro, plantações, pasto) | `scripts/mundo/campos.gd` (as posições ficam nas constantes do topo) |
| Mexer no Beco da Maré (barracos, sopa, oratório) | `scripts/mundo/beco.gd` |
| Criar uma ferramenta ou objeto de mão | `scripts/mundo/objetos.gd` (e registre o nome em `por_nome()`) |
| Criar um bicho novo | `scripts/personagens/animal.gd` |
| Criar uma brincadeira nova | `scripts/personagens/brincadeira.gd` |
| Mudar o comportamento dos guardas | `scripts/personagens/guarda.gd` |
| Mudar como o jogador se move | `scripts/personagens/jogador.gd` |
| Mudar a história (ordem dos eventos) | `scripts/main.gd` |
| Mudar o visual do céu (estrelas, lua, cometas) | `shaders/ceu_maquete.gdshader` |
| Mudar o caminho da lua no mar | `shaders/agua.gdshader` (parte "O caminho da lua") |
| Criar um objeto de mão (como o pão) | `scripts/mundo/objetos.gd` + `figura.segurar(obj, 1)` |
| Mudar o mar (cores, ondas, espuma) | `shaders/agua.gdshader` (veja os `uniform` no topo) |
| Mudar o visual dos personagens | `scripts/personagens/figura.gd` (tabela `TIPOS`) |
| Mudar poses e duração dos gestos, o sentar e o limite do pescoço | `scripts/personagens/figura.gd` (`GESTOS`, `DURACAO_GESTO`, `DURACAO_SENTAR`, `LIMITE_CABECA`) |
| Mudar como o personagem esbarra nas coisas | `forma_caixa()` em `scripts/mundo/maquete.gd` e o raio da cápsula em `jogador.gd` |

Exemplo: para pôr uma casa nova na Vila Baixa, adicione dentro de
`_vila_baixa()` em `maquete.gd`:

```gdscript
casa(Vector3(18, 0, 22), Vector3(4, 5, 4), Color("#e8d0b0"), Color("#8a4a3a"), 0.0)
#      posição            largura/altura/fundo  cor da parede     cor do telhado  giro
```

A casa já vem com base de pedra, vigas de madeira, janelas com persianas,
floreiras e chaminé. A grama não nasce dentro dela: o jogo marca sozinho onde
há construções.

### Materiais pintados

Toda peça usa um **padrão** desenhado por código (sem imagens):

| Padrão | Fica bom em |
|---|---|
| `Materiais.LISO` | objetos pequenos, roupas |
| `Materiais.PEDRA` | muros, castelo, calçadas |
| `Materiais.MADEIRA` | tábuas, portas, barcos |
| `Materiais.TELHA` | telhados |
| `Materiais.REBOCO` | paredes de casa |
| `Materiais.TIJOLO` | chaminés, muros dos degraus |
| `Materiais.TERRA` / `Materiais.GRAMA` | chão |
| `Materiais.TECIDO` | toldos, bandeiras, roupas no varal |

Exemplo de um caixote de madeira um pouco torto:

```gdscript
caixa(self, Vector3(5, 0.4, 30), Vector3(0.8, 0.8, 0.8), Color("#a07a4a"), true, Vector3.ZERO, Materiais.MADEIRA, 0.05)
#                posição             tamanho              cor             colide  giro        padrão             quanto entorta
```

O último número (**quanto entorta**, em metros) é o segredo do estilo: `0.0`
deixa reto, `0.12` dá o ar de "casa feita à mão" e `0.25` deixa bem torto,
como os barracos da Vila Baixa.

**Colisão de peças tortas:** como o desenho entorta, a colisão encolhe um
pouquinho (60% do "quanto entorta") e as quinas são chanfradas. Assim o
personagem não bate num canto invisível e escorrega em volta das quinas, em
vez de enganchar. Isso é feito pela `forma_caixa()`. Pisos e rampas (peças
baixas e largas) continuam caixas normais, para não abrir frestas no chão.

**Diálogos durante o jogo:** quando você fala com um morador, o jogo pausa,
mas os dois continuam vivos: viram um para o outro, se olham e a boca de quem
fala mexe (veja `_virar_para_conversa()` em `scripts/main.gd`).

---

## Controles

| Ação | Teclado/Mouse | Controle |
|---|---|---|
| Andar | WASD / setas | Analógico esquerdo |
| Câmera | Mouse | Analógico direito |
| Centralizar câmera | Q | LB |
| Correr | Shift | L3 ou RB |
| Agachar | C ou Ctrl | B |
| Pular (segure para ir mais alto) | Espaço | X |
| Interagir / avançar | E | A |
| Pausar | Esc ou P | Start |
