# Plano de migração: Carta para a Princesa → Unity

Este plano leva o jogo da Godot para a Unity, trocando o jeito de construir:
o mundo e os personagens deixam de ser montados por código e passam a ser
**modelos prontos montados no editor**, como uma maquete de verdade.

O projeto da Godot fica guardado como está. Ele serve de referência e não é apagado.

---

## Quem faz o quê

| Você (no editor da Unity) | Claude (scripts e arquivos) |
|---|---|
| Monta a vila, o porto e o castelo arrastando peças | Escreve todo o código em C# |
| Cria e exporta personagens no VRoid | Prepara os personagens para receber animações |
| Ajusta luz, céu e cores olhando para a tela | Explica cada passo do editor com calma |
| Escreve diálogos e a carta (JSON, como hoje) | Lê seus JSON e transforma em jogo |
| Joga e dá opinião | Corrige e melhora |

---

## Etapa 0 — Instalar (≈ 1 hora)

1. **Unity Hub**: baixe em unity.com/download e entre com uma conta Unity (gratuita).
2. No Hub, em **Installs → Install Editor**, escolha a versão **Unity 6 mais recente marcada como LTS**
   (LTS = versão estável, recebe correções por 2 anos).
   - Marque o módulo **Windows Build Support**. Os módulos de console só existem
     depois que a Nintendo, a Sony ou a Microsoft aprovar você como desenvolvedor, e isso vem lá na frente.
3. Instale também o **Visual Studio Community** quando o Hub oferecer (para os scripts C#).
4. Crie o projeto: **New project → Universal 3D** (URP), nome `carta-para-a-princesa`,
   numa pasta **fora** da pasta da Godot, por exemplo `Documents\game_dev\carta_unity`.

> URP (Universal Render Pipeline) é o modo de desenho da Unity que funciona
> em PC e em todos os consoles, é leve para a sua GTX 1650 e é onde os
> sombreados de anime funcionam melhor.

---

## Etapa 1 — Pacotes gratuitos

Instalados pelo **Window → Package Manager** (ou por link do GitHub, eu passo cada um):

| Pacote | Para quê | De onde |
|---|---|---|
| **UniVRM** (VRM 1.0) | Abrir os personagens do VRoid | GitHub `vrm-c/UniVRM` (oficial do consórcio VRM) |
| **Cinemachine** | Câmera em terceira pessoa suave, estilo Zelda | Package Manager (Unity) |
| **Input System** | Teclado, mouse e controle de console com o mesmo código | Package Manager (Unity) |
| **Starter Assets – Third Person** | Base pronta de personagem e câmera (vamos adaptar) | Asset Store (Unity, gratuito) |
| **Newtonsoft JSON** | Ler os seus arquivos `dados/*.json` | Package Manager (`com.unity.nuget.newtonsoft-json`) |
| **lilToon** ou **Unity Toon Shader** | Sombreado anime de qualidade (opcional; o MToon do UniVRM já resolve no início) | GitHub `lilxyzw/lilToon` / Package Manager |

**Animações:** pelo **Mixamo** (mixamo.com, gratuito com conta Adobe). Baixar em *FBX for Unity*:
Idle, Walking, Running, Crouch Idle, Crouched Walking, Sneaking, Looking Around (guardas),
Talking (diálogos), Reading (final da carta). Na Unity, marcar cada uma como **Humanoid**:
elas passam a servir para qualquer personagem do VRoid.

**Cenário:** na **Asset Store**, filtrar por *Free* e buscar termos como
`stylized fantasy village`, `stylized nature`, `medieval castle stylized`, `stylized water`, `skybox sunset`.
Escolher **um estilo só** e manter todos os pacotes nele (cores e traços combinando).
Antes de baixar qualquer pacote, eu ajudo a conferir se o pacote é compatível com URP e se a licença permite uso comercial.

---

## Etapa 2 — Protótipo jogável (a prioridade)

Objetivo: **a Aurora e o Zaion andando bonito num pedaço pequeno de vila ao pôr do sol.**
Só depois disso crescemos o mundo.

1. Importar `aurora.vrm` (arrastar para a pasta `Assets/Personagens`).
2. Criar o Zaion no VRoid e importar também.
3. Controlador do jogador com as animações do Mixamo: andar, correr e agachar, com
   transições suaves (Blend Tree) e câmera Cinemachine.
4. Um pedacinho de vila montado com um pacote de cenário: praça, poço, 3 ou 4 casas, arbustos.
5. Luz do entardecer: sol baixo e alaranjado, céu, neblina leve e pós-processamento
   (Bloom, Color Grading, Vinheta) pelos *Volumes* da URP.

**Ponto de decisão:** você joga o protótipo. Se gostar do visual, seguimos. Se não gostar,
trocamos de pacote ou de abordagem antes de investir no resto.

---

## Etapa 3 — Trazer os sistemas do jogo

Cada script da Godot vira um script C#. A lógica já existe e é só traduzida:

| Hoje (Godot) | Na Unity |
|---|---|
| `jogo.gd` (estado da partida, leitura de JSON) | `Jogo.cs` (singleton) + leitor de JSON |
| `dialogo.gd` + `dados/dialogos.json` | `Dialogo.cs` com caixa de texto em UI Toolkit; **mesmo JSON** |
| `jogador.gd` | `Jogador.cs` sobre o Starter Assets, com agachar e esconder |
| `camera_terceira_pessoa.gd` | Cinemachine (quase sem código) |
| `guarda.gd` (patrulha, cone de visão, alerta) | `Guarda.cs` com NavMesh (caminhos automáticos) |
| `npc.gd` + `mapa.json` | `Npc.cs`; NPCs **posicionados por você no editor** |
| `esconderijo.gd` | `Esconderijo.cs` (área de gatilho nos arbustos) |
| `ponto_de_controle.gd` | `PontoDeControle.cs` |
| `dia_noite.gd` + `ceu.json` | `DiaNoite.cs` lendo o **mesmo** `ceu.json` |
| `hud.gd` + `textos.json` | `Hud.cs` com UI Toolkit; **mesmo JSON** |
| Carta + `carta.json` | `Carta.cs` (sorteio de parágrafos e P.S.); **mesmo JSON** |
| `maquete.gd`, `figura.gd`, `materiais.gd`, shaders | **Não migram**: substituídos por modelos, VRoid e sombreados prontos |

**Seus arquivos de conteúdo** vão para `Assets/StreamingAssets/dados/` e continuam sendo
editados do mesmo jeito: `dialogos.json`, `carta.json`, `textos.json`, `config.json`, `ceu.json`.
O `mapa.json` vira opcional, porque posições passam a ser arrastadas no editor.

---

## Etapa 4 — O reino completo

Montar no editor, por regiões, seguindo o mapa atual:
**Vila Baixa e porto → Mercado → Cidade Alta → Castelo**.
Uma região de cada vez, jogando e ajustando entre elas.
Guardas, rotas de patrulha e arbustos-esconderijo entram junto com cada região.

O efeito de **maquete** (desfoque de miniatura nas bordas, base de madeira,
ilhas de papelão ao fundo) entra aqui com *Depth of Field* da URP e alguns modelos simples.

---

## Etapa 5 — Final, polimento e consoles

- Cena final: a princesa lê a carta (animação *Reading* do Mixamo + texto aparecendo).
- Música e sons ambientes.
- Menu, salvar progresso, opções.
- **Consoles:** cadastro como desenvolvedor na Nintendo, Sony ou Microsoft. Com a aprovação
  vem o módulo da Unity para aquele console. Como o jogo já usa URP e o Input System,
  a adaptação fica pequena.

---

## Cuidados

- **Licenças:** usar só pacotes com licença que permita uso comercial (Asset Store
  padrão permite; modelos do VRoid Hub variam, então conferir cada um).
- **Desempenho na GTX 1650:** personagens VRoid exportados com 30–50 mil polígonos,
  sombras em distância moderada. Com isso, a vila inteira roda bem.
- **Guardar o trabalho:** usar **Git** (ou o Unity Version Control) desde o primeiro dia,
  para poder voltar atrás se algo quebrar. Eu configuro isso.

---

## Primeiro passo concreto

Instale o **Unity Hub** e uma versão **Unity 6 LTS** com o projeto **Universal 3D**,
e me diga a pasta onde criou o projeto. A partir daí eu preparo a estrutura de pastas,
os pacotes, os seus JSON e o primeiro script do jogador.
