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
  - **Feito no Vagon (03/12/2026):** objetos clicáveis (`Interacoes`, `Interagivel`, `Acao`, `Porta`) e a atmosfera (`Ambiente`: luz, chuva, neon, sirenes, filtro). O jogo continua igual; há um teste automático, `tools/teste_cena01.gd`. Detalhes em `docs/arquitetura.md`.
  - **Falta separar:** câmeras por cômodo e a abertura (Timeline).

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

### Feito no Vagon (03/12/2026, ainda não enviado ao GitHub quando escrito)
- **Decisões da Cena 1 no jogo** (formas simples provisórias; textos nos 4 idiomas; teste automático cobre tudo):
  - "beber" saiu; examinar o corpo revela que ele está sem sangue e parece morto há meses;
  - taça: pegar (vai para o inventário) e, se quiser, levar até a **pia da cozinha** e lavar;
  - computador: ver / apagar (a polícia recupera o rosto) / **formatar** (não recupera);
  - **geladeira**: abrir revela a bolsa O−; levar = inventário (alimento para depois); deixar = prova **contra o Julian**;
  - **abridor de cartas** na mesa do escritório; com ele, o quadro da Élodie sai da moldura (fica a moldura vazia);
  - **carrinho de limpeza** no fim oeste do corredor; com o material, aparecem as **digitais** para limpar na sala;
  - convite: ler ou levar (efeito ainda a definir);
  - **inventário** discreto sob os medidores ("Levando: ...") e no resumo final ("Ela levou");
  - resumo final separa as provas contra a Clara, o que falta na cena e o que aponta para o Julian; tudo fica em `Estado.provas` para os próximos capítulos.
  - Propostas do Claude (o autor pode trocar): os tempos de cada ação, a pia como lugar de lavar, o carrinho no fim oeste, digitais só aparecem com o material.
  - Ainda **não** feito: consumir a bolsa de sangue (a fome não desce mais nesta cena), roupa de cama/lavadora, arrastar ou enrolar o corpo, a janelinha que mostra o destino.
- **Luz assada (teste):** `tools/montar_luz_assada.gd` monta `scenes/cena01_luz.tscn` (apartamento + LightmapGI + cópia das luzes noir); o cálculo foi feito no Vagon (3 min 48 s na T4) e o jogo já carrega o resultado (`cena01_luz.lmbake` + `.exr`, 3 MB). F11 liga e desliga. **Resultado: quase nenhuma diferença visível**, porque só a luz rebatida foi calculada (as luzes seguem ao vivo, para o F9 e o neon funcionarem). O próximo teste seria assar a luz direta também (modo "Estático"): sombras suaves e mais leve no notebook, mas a luz deixa de mudar ao vivo. Decisão do autor.
  - Para recalcular: ligar o complemento `addons/_assar_luz` (aperta "Bake Lightmaps" sozinho) e abrir o editor com `--rendering-method forward_plus`. Só no Vagon.
  - O `apartamento.glb.import` agora gera UV2 para luz assada (`light_baking=2`, texel 0,1): a primeira importação no notebook vai demorar mais.
- **Os 3 gigantes da Meshy, emagrecidos** (em `assets/props/objetos/`, já abrem no Godot):
  - carrinho de limpeza: de 5,5 milhões para 15 mil triângulos (1 MB). **Já está no jogo**, no lugar do carrinho de formas, no fim oeste do corredor; pano de juta: de 2,9 milhões para 4,5 mil (0,6 MB);
  - prateleira de garagem: de 2,9 milhões para 15 mil (1,3 MB). Ela é feita de 20 mil cascas soltas e o `emagrecer.py` empacava em 85 mil. Para esses casos há o novo `art/blender/emagrecer_assando.py`: derrete o modelo numa casca só, reduz e "assa" a pintura do original num mapa novo pela placa. **Só no Vagon** (precisa de GPU e memória).
  - o `emagrecer.py` agora repete o corte quando a primeira passada fica longe do alvo.
  - O vestido não foi refeito: já estava leve (12 mil triângulos, feito no notebook) e é de um caminho de teste; a Clara usa o modelo inteiro da Tripo.
- **Modelos da comunidade Meshy (03/12/2026, todos CC0, livres para jogo):** baixados pela conta com plano (a conta grátis aialtworlds não baixa da comunidade). Originais em `09_cenario/objetos/` e `09_cenario/rua/`; versões leves em `assets/props/`.
  - **No jogo:** envelope lacrado (`Sealed_Letter`) sobre o convite; moldura de madeira dourada (`Weathered_Gilded_Frame`) no quadro da Élodie; adaga fina como abridor de cartas (`Letter_Opener`); letreiro "MOTEL" (`Midnight_Motel_Neon`, brilha com a própria pintura) e prédio de tijolo com escada de incêndio (`Abandoned_Brick_Tenement`) no vizinho visto da sacada.
  - O convite e a moldura antigos estão fundidos na malha do apartamento: o modelo novo fica **por cima** (`_pecas_meshy` em `cena01.gd`). Para tirar os antigos de vez, apagar em `art/blender/apartamento.py` e reassar a luz.
  - **Julian provisório:** "Man in White Suit" (CC0), homem rico de terno branco e gravata vinho, deitado de costas na cama (15 mil triângulos; original em `02_personagens/Julian_Provisorio/terno_branco/`). As duas marcas de mordida foram para o pescoço do modelo. **Riggado no Mixamo** (grátis, conta Adobe; 41 ossos `mixamorig:`, sem dedos; pose original de braços para baixo): `assets/personagens/julian_provisorio_rig.glb`, FBX em `02_personagens/Julian_Provisorio/julian_mixamo_rig.fbx`. Testado dobrando braço, perna e cabeça: deforma bem. Vem em pé e é girado no código (números fixos: com esqueleto, a caixa da malha não acompanha o giro).
  - O detetive de terno escuro baixado antes ficou guardado em `02_personagens/Julian_Provisorio/` (rejeitado: não parece rico).
- **Animações do Mixamo na Clara (04/12/2026):** 5 animações grátis, **ligadas às ações da Cena 1**:
  - **Abertura:** depois da narração, ela está deitada de costas na cama ao lado do Julian, se senta (só a 1ª metade de `levantar`) e sai da cama pelo lado direito, olhando para ele (`player.acordar` em `_start`). A jogadora começa ali, em (11,65; 1,7), e não mais ao pé da cama.
  - **examinar:** examinar o corpo e limpar digitais; ajoelhar rápido para pegar a bolsa (está no chão).
  - **pegar** (alcança à altura de mesa/prateleira): taça, levar convite, levar quadro, abridor, bolsa de sangue, carrinho.
  - **arrastar:** esconder o corpo (repete até a fala fechar).
  - **abrir_porta:** só o empurrão inicial, ao abrir ou fechar qualquer porta (o resto da animação atravessa a porta).
  - Em código: `player.acao(nome, velocidade, de, ate)`; na cena, `_anima(...)`. A ação para no fim, quando a fala fecha (`_close`) ou quando a jogadora anda.
  - **Arrastar de verdade (ligado, 04/12/2026):** `scripts/arrasto.gd` leva a Clara até o pé da cama, ela agarra os tornozelos e arrasta de costas até a banheira (caminho contornando a cama e a porta aberta do banheiro). O corpo do Julian vira um boneco de pano (ragdoll: 14 PhysicalBone3D, juntas de cone, chão e cama numa camada só dele, a 64) e vem mole, arrastando pelo chão. Os pés vão às mãos dela por "mola" (velocidade a cada quadro), **não** por junta: PinJoint de pé de 1 kg numa mão sem massa explodia o boneco. Duas câmeras fixas (`marcos` no Arrasto): do quarto olhando a porta do banheiro (x < 9,7) e do canto do banheiro (x < 7,1). No fim escurece, o corpo vai deitado para a banheira e vem a fala. Limite conhecido: o boneco não bate em parede nem porta (só chão e cama), então os pés podem atravessar a folha da porta por um instante. `USAR_ARRASTO = false` em `cena01.gd` volta à versão simples.
  - **Corpo do Julian:** ao escolher examinar ou esconder, a câmera sai do close do corpo para um plano mais aberto, do pé da cama, com os dois (`_plano_cama`). No esconder, o corpo só sai da cama quando a fala acaba (enquanto ela fala, está puxando). Conferido em foto com ela em 3 lugares diferentes ao redor da cama.
  - **Limite:** nos outros closes (convite, quadro, geladeira) a câmera enquadra só o objeto e o gesto quase não aparece. A Clara volta a ficar visível durante o gesto, a não ser que a câmera do close esteja a menos de 60 cm dela.
  - `levantar` (levanta do chão, deitada de costas), `examinar` (ajoelha e examina algo no chão), `pegar` (pega algo do chão com uma mão), `abrir_porta`, `arrastar` (agachada puxando algo pesado, sem sair do lugar; repete).
  - Arquivos: FBX em `02_personagens/Clara/mixamo/animacoes/`; GLB do jogo `assets/personagens/clara_animacoes_mixamo.glb`, feito com `art/blender/juntar_anims_mixamo.py` (as instruções de como baixar estão no topo dele). Carregadas em `_animacoes_mixamo()` no `player.gd`.
  - **Como passam para a Clara:** um mapa de ossos (`assets/personagens/mixamo_bonemap.tres`) nos `.import` do `clara.glb` e do GLB de animações. O Godot redireciona tudo na importação. **Efeito colateral:** os ossos da Clara passaram a ter os nomes padrão do Godot (`Hips`, `LeftUpperArm`...), não mais `mixamorig_...`. wait, walk e run continuam iguais (conferido em foto).
  - **Lição:** baixar no **Y Bot, "With Skin"**. Duas tentativas falharam: com a própria Clara enviada ao Mixamo, ela saiu agachada (até a prévia do site mostra); e "Without Skin", o esqueleto vem com pose de descanso estragada e as rotações saem tortas. O FBX da Clara para o Mixamo (`02_personagens/Clara/mixamo/clara_para_mixamo.fbx`) ficou guardado, mas não precisa ser usado.
  - **Taça (`Wine_Glass`) baixada mas não usada:** a taça do Blender tem a marca de batom (pista) e é de vidro; a da Meshy vem opaca.
- **Faxina:** `.gitattributes` (fim de linha LF) e versões corrigidas no `CLAUDE.md` e no `CONTEXTO.md`.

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
- **Versões:** Godot 4.7.2 e Blender 5.2 (corrigido no `CLAUDE.md` e no `CONTEXTO.md`).
