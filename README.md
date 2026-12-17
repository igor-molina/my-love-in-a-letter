# Carta para a Princesa

Aventura de furtividade em terceira pessoa num pequeno reino-ilha com visual
**pintado à mão**, inspirado em jogos como Sea of Thieves: casas tortas de
enxaimel, telhados de telha, mar com espuma, grama que balança com o vento,
pores do sol bem coloridos e noites muito estreladas, com estrelas cadentes,
cometas e uma lua enorme refletindo no mar. Os personagens têm estilo
anime: olhos grandes e brilhantes, cabelo em mechas, contorno e sombra de
desenho. Um leve desfoque de miniatura lembra que tudo é uma maquete.

Zaion, um rapaz da Vila Baixa, é amigo de longa data da princesa Aurora, que
desce escondida, de véu, para conversar com ele no poço. Ele é apaixonado por
ela; ela gosta dele, mas não se sabe se é como amigo ou algo a mais. Quando ele
finalmente tenta se declarar, o rei chega com os guardas, humilha os dois e
tranca Aurora na torre do palácio. Zaion escreve uma carta de amor e precisa
atravessar o reino, dar a volta nas barricadas, entrar no castelo e no palácio
sem ser visto pelos guardas. A Vila Baixa é cheia de vida: tem crianças
brincando de pega-pega, de roda e de bola, uma fazenda com moinho, plantações
e bichos (os **Campos**), e o **Beco da Maré**, onde os mais pobres do reino
dividem a sopa da Irmã Clara. **O jogador só descobre o que a carta
diz quando a princesa a lê.** O texto é montado a partir das escolhas da
conversa e da forma como a jornada aconteceu.

## Como rodar

1. Godot **4.7** (renderizador Forward+).
2. Importe `project.godot` e aperte **F5**.

## Estrutura

```
cenas/main.tscn           cena principal (o mundo é montado por código)
dados/*.json              ← TUDO que você pode editar sem programar
  config.json             nomes, velocidades, visão dos guardas, câmera
  dialogos.json           conversas e escolhas
  carta.json              parágrafos da carta de amor
  mapa.json               NPCs, guardas, arbustos, lampiões
  ceu.json                cores do dia, do pôr do sol e da noite
  textos.json             textos da interface
scripts/
  autoload/jogo.gd        estado global e montagem da carta
  autoload/dialogo.gd     caixa de diálogo
  cenas/cena_abertura.gd  cutscene de abertura (o poço, o rei, a humilhação, a torre)
  mundo/maquete.gd        construção do cenário (ilha, casas, castelo, porto)
  mundo/dia_noite.gd      ciclo de dia e noite
  personagens/            jogador, câmera, guardas, NPCs, visual das estatuetas
  ui/hud.gd               interface, leitura da carta, pausa
shaders/                  visual pintado: céu, mar, grama, folhagem e paredes
  util/materiais.gd       (em scripts/) fábrica de materiais com padrões
docs/COMO_CRIAR.md        guia para contribuir
```

Leia **[docs/COMO_CRIAR.md](docs/COMO_CRIAR.md)** para aprender a editar.

## Pensando nos consoles

- Os controles já funcionam com controle (Xbox/PlayStation) e não dependem do mouse.
- A interface usa apenas fontes do sistema. Para consoles será preciso embutir
  um arquivo de fonte (`.ttf`) no projeto.
- Exportar para consoles exige ser desenvolvedor licenciado (Nintendo, Sony,
  Microsoft) e usar um parceiro de *porting* da Godot, como W4 Games ou Lone Wolf
  Technology. Escrever o jogo em GDScript puro, como está, facilita esse caminho.
