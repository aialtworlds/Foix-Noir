# Últimas decisões (até 03/12/2026)

Resumo curto para quem pega o projeto agora, inclusive o Claude que roda no Vagon. O quadro completo está em `docs/CONTEXTO.md`. Leia este arquivo primeiro e depois aquele.

## 1. Onde trabalhamos
- **Novo PC na nuvem (Vagon, 03/12/2026).** Máquina AWS g4dn.xlarge: Windows Server 2025, 4 núcleos, 16 GB de RAM e placa NVIDIA T4. O projeto está clonado em `C:\Users\Administrator\Desktop\Foix-Noir`.
- **O notebook continua valendo** (4 GB, Intel HD 4000). O jogo segue mirando PCs fracos e o renderizador GL Compatibility. No Vagon é só o trabalho pesado que fica mais fácil.
- **Os dois lados se sincronizam pelo GitHub** (`aialtworlds/Foix-Noir`). Quem terminar uma parte salva e envia; o outro baixa antes de começar.
- **Use um Claude de cada vez.** O limite de uso é da conta, então o Claude do notebook e o do Vagon gastam do mesmo saldo.
- **As pastas pesadas ficam fora do Git:** `01_referencias` a `07`, `09_cenario` e `04_texturas/AmbientCG`. Para o Vagon, precisam ir por outro caminho (Google Drive ou zip).

### O que fazer no Vagon
- **Instalar:** Godot 4.7.2 e Blender 5.2, os dois grátis.
- **Blender:** renderizar pela placa de vídeo (Cycles com OptiX), não mais pelo processador.
- **Personagens:** gerar e ajustar ali os modelos pesados que travavam o notebook. Por exemplo, os 3 gigantes da Meshy e o vestido de milhões de triângulos.

## 2. Engine: fica a Godot (recomendação; o autor ainda pode mudar)
A troca para Unity ou Unreal foi avaliada em 03/12/2026. Com o Vagon, as duas rodariam. A recomendação foi **ficar na Godot**, por quatro motivos:
- o projeto ficaria preso ao Vagon, porque o notebook não abre Unreal e mal abre Unity;
- na Unreal, a lógica fica em Blueprints, que o Claude não edita bem;
- seria preciso refazer a cena 1, a interface e os diálogos;
- o jogo deixaria de rodar em PCs fracos.

Se o visual desejado só existir na Unreal (luz Lumen, personagens MetaHuman), decidir **antes** de a cena 1 crescer. Ideia em aberto: um teste lado a lado com o mesmo quarto em luz noir na Godot caprichada.

## 3. Interface "cinema interativo"
Ideias de Indigo Prophecy, com visual próprio:
- **Sem relógio com números.** No lugar, uma barra de tempo que encolhe e passa do azul (seguro) para o vermelho (risco).
- **As ações não mostram quanto tempo custam.** Mostrar isso tiraria o mistério, a tensão e o risco.
- **Gestos de mouse:** setas curvas que se preenchem conforme o mouse se move.
- **Marcadores** sobre os objetos e **dois círculos** na sequência de ação.
- **Câmera de segurança** no canto da tela quando as sirenes tocam.

Detalhes em `docs/CONTEXTO.md`, seção "Interface".

## 4. Modelo de jogo e arquitetura
- **Modelo:** aventura narrativa híbrida no espírito de Indigo Prophecy / Heavy Rain. As escolhas **mudam caminhos**, não são só enfeite.
- **Cinco princípios do autor:**
  1. narrativa por perspectivas;
  2. cenários reutilizáveis;
  3. câmeras de cinema fixas;
  4. poucas interações contextuais: examinar, pegar, usar, conversar, escolher, agir sob pressão;
  5. consequências persistentes.

  Ver `docs/arquitetura.md`.
- **Separar o código em módulos antes de criar as ações novas.**
  - **Feito:** o `Estado` (`scripts/estado.gd`, autoload). É o "cérebro" que guarda atributos, marcas, provas, pistas, inventário e relações, e sabe salvar e carregar.
  - **Falta separar:** objetos clicáveis (componente `Interagivel`), câmeras por cômodo, luz e chuva, e a abertura (Timeline).

## 5. Cena 1, "Despertar" (design completo em `docs/cena-01-escolhas.md`)
- **Abertura de cinema:** voz da Clara; ela acorda ao lado do Julian e se levanta; só então o jogador assume.
- **A Clara sempre vai até o lugar da ação.** A janelinha do canto mostra o destino.
- **O corpo do Julian não tem sangue e parece morto há meses.** A opção "beber" sai do jogo.
- **Objetos:**
  - **taça:** lavar (deixa menos rastro) ou levar (vira pista de que algo falta);
  - **convite:** levar ou deixar;
  - **computador:** apagar a gravação (a polícia recupera rápido) ou formatar (a polícia não recupera neste Ato);
  - **carrinho de limpeza no corredor:** é de onde vem o material de limpeza;
  - **quadro da Élodie:** para tirar, precisa do abridor de cartas do escritório;
  - **bolsa de sangue O− na geladeira:** levar faz dela um consumível; deixar vira prova contra o Julian.
- **Precisa de inventário.**
- **Consequências para os próximos capítulos:**
  - **Procurada:** rosto na câmera, digitais, taça.
  - **Quem ajuda:** a confiança do ex-cavaleiro e da Élodie.
  - **Pistas:** linhas de investigação sobre quem apagou a memória dela.

## 6. Pendências com o autor
- **Cena 1:**
  - o efeito do convite;
  - que rastro sobra quando a taça é lavada;
  - confirmar as propostas marcadas em `docs/cena-01-escolhas.md`;
  - o autor ainda vai descrever mais opções.
- **A fazer depois:**
  - a abertura com narração (voz a decidir);
  - os NPCs;
  - os sons ambientes (Freesound, CC0);
  - mais materiais;
  - física de cabelo e vestido, e a boca mexendo.
- **Conferir jogando:**
  - a sensação dos gestos;
  - o visual da barra de tempo.

## 7. Regras de sempre
- **Idioma:** conversa em português. Os textos do jogo nascem em inglês e vão para `data/i18n/textos.csv` (EN, PT_BR, ES, FR).
- **Sem orçamento:** só recursos gratuitos.
- **Explicações:** muito simples, com comparações do dia a dia.
- **Commits:** só quando o autor pedir.
- **Versões:** na prática, o projeto é Godot 4.7.2 e Blender 5.2. Alguns pontos do `CLAUDE.md` ainda dizem 4.4.1 e 4.2.
