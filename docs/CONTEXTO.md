# Foix Noir: contexto para continuar o trabalho

Leia este arquivo primeiro. Ele resume tudo o que foi decidido nas conversas com o autor. **Resumo das decisões mais recentes (Vagon, engine, arquitetura, Cena 1): `docs/ultimas-decisoes.md`.**

## Como trabalhar com o autor
- Conversa em **português**. Os textos do jogo nascem em **inglês** (original) e vão para a tabela com PT-BR, ES e FR (`data/i18n/textos.csv`). Nunca escrever texto de jogo direto em português no código.
- O autor prefere **perguntas clicáveis** (opções) quando há decisões a tomar.
- **Direção visual: estilo noir assumido** (decidido em 02/12/2026, substitui a meta de realismo fotográfico). Personagens mais simples, com a atmosfera vindo da luz: sombras duras, contraluz, chuva, rostos parcialmente na penumbra. Nada com cara de "lego" ou de boneco de plástico: o simples tem que parecer intencional. A imagem da Élodie (`docs/referencias/elodie_tpose.png`) continua valendo como referência de **design** da personagem (rosto, sardas, cabelo), não de nível de detalhe.
- **Explicar de forma muito simples**, com comparações do dia a dia e sem jargão técnico.
- **Sem orçamento**: só ferramentas e recursos gratuitos. Não sugerir opções pagas, nem "baratas".
- Não usar uma ferramenta já reconhecida como inadequada. O MakeHuman/MPFB foi descartado para personagens.
- O autor não tem experiência em programação. A engine é **Godot 4.7.2**, e o Blender (5.2) roda por script.

## Hardware do autor (limita tudo)
Notebook com Intel Core i5-3317U (2 núcleos), **4 GB de RAM** e **Intel HD 4000** (2012, sem Vulkan). Consequências:
- Só o renderizador **GL Compatibility** do Godot. O Forward+ não roda.
- Blender instalado é o **5.2** (não o 4.2). Renderizar por GPU (EEVEE, Workbench) em modo `-b` trava; usar **Cycles na CPU**.
- Unreal Engine e **MetaHuman estão fora**: pedem 32 GB de RAM e uma GPU de 8 GB. Avaliado em 02/12/2026.
- Os modelos da Meshy (imagem para 3D) saem como "estátuas": peça única, sem esqueleto, sem expressões, pesados (70 a 240 mil triângulos) e com textura "picotada". Servem no máximo como referência de formato.

## A história (resumo)
Noir melancólico, esperança amarga, dias de hoje, Louisiana: Baton Rouge, New Orleans e a cidade fictícia de New Foix.
- **Clara**: protagonista. Acorda numa cena de crime em Baton Rouge, ao lado de Julian Thibodeaux morto, sem memória. A memória foi apagada de propósito (o culpado ainda está em aberto; propor alternativas). A personalidade é definida pelo jogador. Tem muita narração interna noir.
- **Élodie**: vampira de New Orleans, transformada na virada dos anos 1920. Pintora talentosa e depressiva. Lê memórias e as pinta em quadros, cobrando dinheiro ou favores. Os quadros podem sair incompletos.
- **Ex-cavaleiro caído** (Baton Rouge): bode expiatório, quer limpar o nome. Mentor de Clara.
- **Barões**: Baton Rouge é decadente e festivo; New Orleans, burocrata e legalista; New Foix, velho, recluso e misterioso. Estrutura feudal, com Barão e cavaleiros.
- **Linhagens** (o autor tem mais): Etemmu (como os Capadócios), Janos (Giovanni), Andros (Gangrel + Brujah), Saparava (Malkavian + Tzimisce + Ravnos), Arcani (Tremere). Pergunta em aberto: existe conflito entre Janos e Etemmu?
- **Fraquezas**: sol, fogo, fome com perda de controle e fé verdadeira (rara).
- **Jogabilidade**: hubs como em Bloodlines e cenas de escolha como em Indigo Prophecy. Câmera alternada (terceira pessoa para explorar, primeira para examinar). Humanidade e Mente. Combate raro e pesado.

Detalhes em `docs/notas-de-design.md` e `docs/cena-01-despertar.md`. **Princípios e módulos do projeto: `docs/arquitetura.md`** (perspectivas, cenários reutilizáveis, câmeras de cinema, interações contextuais, consequências persistentes). **Redesenho da Cena 1 (escolhas que mudam caminhos, 03/12/2026): `docs/cena-01-escolhas.md`** (a Clara sempre vai até o lugar das ações; consequências: procurada, quem ajuda, pistas).

## Estado atual
- **Cena 1, "Despertar"**, jogável: `scenes/cena01.tscn` + `scripts/cena01.gd`, `scripts/ui.gd`, `scripts/player.gd`. Tem:
  - abertura;
  - cronômetro de 6 minutos;
  - 14 interações;
  - três saídas;
  - crise com escolha cronometrada (linhagem provisória);
  - QTE;
  - resumo final.
- **Planta nova (03/12/2026)**, com a divisão de cômodos tirada de uma planta da Meshy (o modelo da Meshy em si não serve: peça única, sem textura, pesado). Apartamento de 13 × 18 m:
  - em cima (norte), da esquerda para a direita: escritório (câmeras), banheiro e suíte (Clara acorda aqui); o banheiro só tem porta pela suíte;
  - no meio: circulação e sala (bar e quadro da Élodie na parede oeste, aparador com a coleção na parede norte), com a **sacada a leste**, atrás de um vidro com persiana; o prédio vizinho com o neon fica a leste;
  - embaixo: cozinha americana (canto sudeste), hall de entrada e dois quartos **trancados** (Hóspedes e Quarto: dizem "Porta trancada" e não abrem; podem guardar algo no futuro);
  - fora: **corredor do prédio** ao sul (z 18 a 21), com o elevador, a escada de serviço e a porta do vizinho.
  - 7 portas na lista `doors` da planta, que abrem com E e têm colisão; `"locked": true` tranca uma porta. Ideia em aberto: a faca fora do lugar na tábua da ilha pode virar pista.
  - No Blender, os móveis antigos foram reaproveitados com `desloc(dx, dz)`, que move um grupo inteiro.
- **Apartamento modelado no Blender por script**: `art/blender/apartamento.py` e `art/blender/texturas.py`, que geram `assets/models/apartamento.glb`. A planta compartilhada com as colisões do Godot está em `data/cena01_layout.json`.
- **Multilíngue**: `data/i18n/textos.csv` com EN, PT_BR, ES e FR, e escolha de idioma na abertura. ES e FR precisam de revisão nativa.
- **Clara (03/12/2026), caminho atual**: gerada INTEIRA na Tripo, numa peça só (imagem por 40 créditos + modelo 3D por 40; referência em `02_personagens/Clara/referencia_v1.png`, cabelo preto chanel, vestido vinho, meia-calça, salto vermelho). **Rig feito pelo Auto Rig da própria Tripo** (20 créditos, esqueleto Mixamo de 55 ossos com dedos): deforma muito melhor que o meu rig por script. `art/blender/preparar_rig_tripo.py` põe na altura (1,70 m), tira a esfera auxiliar que o importador cria e testa uma pose. Saída `assets/personagens/clara.glb` (28 mil triângulos, 1,5 MB, textura 2K). O rig por script (`art/blender/riggar_personagem.py`) fica como reserva; deformava mal ombros e pernas. Créditos da Tripo depois disso: 158.
  - **Animações (03/12/2026)**: da aba Animate da Tripo, as 3 que ela deixa exportar de graça: `wait` (parada, mão na cintura, 6 s), `walk` (2,3 s) e `run` (1,25 s), com "Animation stay in Place". O arquivo animado é `02_personagens/Clara/clara_vestido_vinho_animada_tripo.glb`; `preparar_rig_tripo.py` mede a altura na pose de repouso, guarda a escala no objeto raiz (não "assa", senão os passos ficam pequenos), remove a esfera auxiliar e zera o deslocamento horizontal do quadril (a corrida vinha 88 cm à frente). Conferido no Godot: as três ficam no lugar.
  - **No jogo (03/12/2026)**: `scripts/player.gd` carrega `clara.glb` (girado 180°: o modelo olha para +Z) no lugar do boneco de formas. Parada toca `wait`, WASD toca `walk` (1,6 m/s) e **Shift** toca `run` (3,6 m/s), com mistura de 0,25 s entre elas. Ação `run` em `cena01.gd`; texto HINT atualizado nos 4 idiomas. Ainda sem física de cabelo/vestido e sem boca que mexe. Plano de troca de roupa (só a Clara): mesma cabeça + corpos vestidos diferentes, todos no mesmo esqueleto; os outros personagens são peça única.
- A tentativa anterior (Frankenstein de peças avulsas da Tripo, abaixo) ficou feia e foi abandonada.
- **Personagem base feminina (03/12/2026)**: `assets/personagens/base_feminina.glb`, montada e riggada por `art/blender/montar_feminina.py` a partir das peças da Tripo em `02_personagens/Tripo_Feminina/` (corpo de lingerie, cabeça careca, mãos; antebraços e pés vêm dos "módulos articulados", porque o corpo da Tripo termina no cotovelo e no tornozelo). 1,68 m, 31 mil triângulos, 2,2 MB, 8 peças separadas (dá para trocar cabeça e mãos) num esqueleto de 53 ossos com nomes do Mixamo, incluindo 3 ossos por dedo e polegar (no Godot o ":" vira "_", igual aos arquivos do Mixamo). Palmas viradas para as coxas. O antebraço entra mais fino e fundo no braço para esconder o encaixe, mas ainda se vê um "degrau" no cotovelo. Pesos do corpo suavizados (sentada dobra sem rasgar) e ponta do braço afinada até o antebraço (cotovelo sem degrau). Ainda não está no jogo.
- **Roupa (teste, 03/12/2026)**: vestido midi da Meshy (`02_personagens/Roupas/Draped_Midi_Dress/`), emagrecido de 3 milhões para 12 mil triângulos por `art/blender/vestido_leve.py` (em etapas de 10x: assim cabe em 4 GB; os 3 gigantes da Meshy foram emagrecidos depois no Vagon; veja docs/ultimas-decisoes.md). `art/blender/vestir_feminina.py` ajusta altura e largura ao corpo, empurra o tecido para fora da pele, pinta de cetim vinho fosco (cor lisa: o vestido não tem UV/textura), copia os pesos do corpo (a saia segue 45% o quadril para não rasgar entre as pernas) e apaga a pele que fica coberta. Saída: `assets/personagens/base_feminina_vestido.glb` (9 peças, 2,4 MB). Ainda aparece o sutiã cinza no decote e uma manchinha no quadril; sentada, a saia estica (sem simulação de tecido).
- **Personagens**: a Clara já é o modelo da Tripo (acima), e desde 04/12/2026 tem também 5 animações do Mixamo (levantar, examinar, pegar, abrir porta, arrastar), usadas na abertura (ela acorda e sai da cama) e nas ações da Cena 1; ver docs/ultimas-decisoes.md. Julian ainda é **provisório**: desde 03/12/2026 é um modelo da Meshy (homem rico de terno branco, CC0) deitado na cama, riggado no Mixamo; ver docs/ultimas-decisoes.md. Tentativa com MPFB descartada pela qualidade (o script `art/blender/personagens.py` fica só como referência de esqueleto Mixamo).
- **Renderizador**: GL Compatibility, o único que roda no notebook do autor.
- **Pastas de assets** (feito em 02/12/2026): `01_referencias` a `08_creditos` na raiz do repositório, cada uma com `.gdignore` para o Godot não importar o material bruto. O que entra no jogo vai para `assets/`. Em 02/12/2026 foi criada a `09_cenario` (rua, objetos, pedra_e_estatuas) e entraram 36 modelos da Meshy (plano gratuito, CC BY 4.0: dar crédito; lista em `08_creditos/meshy.md`). Eles vêm pesados (FBX de 40 a 200 MB, texturas grandes, todos com 1,90 m na maior medida). 30 deles já foram enxugados por `art/blender/emagrecer.py` (um modelo) e `art/blender/emagrecer_todos.ps1` (lista com tamanho real, triângulos e textura de cada um) e estão em `assets/props/` (rua, objetos, pedra_e_estatuas, personagens): 2 a 20 mil triângulos, texturas de 512 ou 1024, 17,7 MB no total. Ficaram de fora os 3 gigantes (Garage_Storage_Wall_Rack, Folded_Burlap_Cloth, Grand_Oak_Hotel_Housekeeping_Cart, de 3 a 5,5 milhões de triângulos): o Blender fica sem memória com 4 GB. Para esses, gerar de novo com menos polígonos na própria Meshy.

## Próximos passos combinados
1. **Personagens modulares no estilo noir**: um esqueleto único (compatível com Mixamo), com cabeças, corpos, cabelos, roupas e acessórios trocáveis, tom de pele ajustável e expressões por blend shapes na cabeça. Cabeça e corpo separados, com encaixe padronizado no pescoço. Leves, para rodar na HD 4000.
2. **Iluminação noir** no Compatibility: sombras duras, contraluz, chuva e penumbra. É a luz que carrega a atmosfera.
3. **Texturas gratuitas** (CC0): **feito em 03/12/2026** para pisos, paredes, teto e mármores (ver "Texturas reais" abaixo). Móveis e portas também feitos no mesmo dia. Falta: o espelho que não reflete (e metais lisos).
4. **Sons** (Freesound, CC0): chuva no vidro, chuva aberta, trovão, sirene, salto alto em madeira e em mármore, elevador, cidade à noite, sussurro. Também um jazz noir com trompete.

## Interface "cinema interativo" (03/12/2026, inspirada nas ideias de Indigo Prophecy, com visual próprio)
O autor prefere a interface misteriosa: **sem relógio com números** e **sem mostrar quanto tempo cada ação custa** (isso tira o mistério, a tensão e o risco).
- **Barra de tempo** (`ui.set_timer`): linha fina no alto que encolhe para o centro e muda de azul (seguro) para vermelho (risco), piscando no último quarto. Quando uma ação gasta tempo, a barra desce devagar e a tela mostra só "· · ·".
- **Marcadores** (`scripts/ui_marcas.gd`): losango fino que respira sobre cada objeto visível a até 5 m; o mais perto fica maior, com o nome e um "E". Substituiu o texto "[E] ..." de baixo.
- **Gestos** (`scripts/ui_leque.gd`, `ui.gesto(...)`): cada opção é uma seta curva saindo do centro numa direção. O ponteiro some; mover o mouse desenha um rastro dourado a partir do centro, a seta daquela direção se preenche de vermelho, e ao completar ~120 px de movimento a ação acontece (mouse parado: o rastro volta ao centro). Um toque em WASD/setas também escolhe; números 1-9 também. Usado nas ações dos objetos e na crise; com tempo, um anel vermelho se fecha no centro (sem escolha = -1, a Clara congela). O menu de idioma e a tela final continuam com o painel antigo (`ui.choose`).
- **Dois círculos** (`scripts/ui_circulos.gd`) no lugar das letras da sequência de ação: círculo da esquerda = WASD, da direita = setas; o pedaço aceso diz a direção e o lado; anel de tempo em volta.
- **Câmera de segurança** (`_cftv()` em `cena01.gd`): quando as sirenes tocam, uma janelinha 320x180 no canto mostra o corredor do prédio (SubViewport com câmera própria, filtro `shaders/cftv.gdshader`: preto e branco, chiado, linhas). Desliga nas saídas, na captura e no final. Um mostrador âmbar (Label3D) sobre o elevador sobe do andar 1 ao 14 enquanto a polícia chega.
- Texto novo: `GESTURE_HINT` (4 idiomas).

## Texturas reais do apartamento (03/12/2026)
13 materiais CC0 do AmbientCG, em 1K JPG, baixados direto do site para `04_texturas/AmbientCG/<ID>/` (pasta fora do Git; o `.glb` gerado já leva as imagens). `art/blender/apartamento.py` monta cada material com `pbr()`: cor + relevo (NormalGL) + aspereza (reduzida a 512). Se a pasta não existir, volta às texturas procedurais antigas.
- Pisos: suíte WoodFloor064 (madeira escura), sala WoodFloor051 (tacos, tingidos de nogueira), escritório WoodFloor043 (tábuas velhas), **hall Tiles074 (xadrez de mármore preto e branco)**, banheiro Tiles138 (azulejo preto), sacada Tiles141, corredor Carpet015 (carpete vermelho de hotel).
- Paredes: reboco Plaster001 tingido com a cor de cada cômodo (cor média da textura antiga); externa Concrete034; banheiro Tiles107 (azulejo branco envelhecido); teto Plaster007 escurecido.
- Mármores: tampo Marble012 (branco), mármore negro Marble006.
- Móveis (mesma data): madeira escura Wood051 (móveis e folhas das portas), madeira clara Wood049 (espreguiçadeiras, tábua), veludo Fabric030 tingido de vinho e de verde (cama, sofá, poltronas, cortinas, edredom), linho Fabric036 (lençol, travesseiros), couro Leather030 (bolsa, cadeira, banquetas). Todos tingidos com a cor que o material já tinha. `pbr(..., escala=N)` repete a textura N vezes (via nó Mapping, que vira KHR_texture_transform no glTF): tecidos 6 a 8, couro 6, madeira 2. Metais, vidro, louça e rodapé continuam com cor lisa.
- Coberta da cama refeita: dobras só para cima, espessura para fora (não deixa o lençol aparecer), e a sobra cai na vertical rente à lateral leste e ao pé da cama; a colisão da cama (`cama` na planta) cresceu para cobrir a parte caída.
- Relevo e aspereza reduzidos a 512 dentro do `.glb`: o arquivo ficou com 15 MB (antes das texturas: 4,7 MB).
- Aviso no editor ao importar: "Parse Error: Busy ... ambientcg/browser_widget.tscn" (conflito do AmbientCG com o Dialogue Manager ao carregarem juntos). Não afeta o jogo.

## Complementos do Godot (addons/, instalados em 03/12/2026)
Baixados da Asset Library oficial (links da API do site), ligados em `project.godot` (seções `[autoload]` e `[editor_plugins]`). Carregam sem erro no editor e no jogo. Ao abrir o editor com eles, o Godot oficializou o projeto como 4.7 em `project.godot`.
- **Dialogue Manager 3** (nathanhoad, v3.10.4, MIT): **em uso**. Toda a narração da Cena 1 está em `data/dialogos/cena01.dialogue` (37 trechos: abertura, zonas, cada ação, crise, linhagens, pulo, final). Cada fala tem `[ID:CHAVE]` da tabela `textos.csv`, então as traduções continuam vindo de lá; o inglês no arquivo é só para leitura. Condições no arquivo chamam `tem("flag")` e `pistas()` de `cena01.gd`. O jogo pega as falas com `falar("trecho", depois)` e mostra na mesma caixa de texto de antes. Os menus de ação (com custo em segundos) e a escolha cronometrada da crise continuam no código. O arquivo foi gerado por `tools/gerar_dialogo_cena01.ps1`; depois de editar o `.dialogue` à mão, não rodar o gerador de novo. Fala nova: criar a chave no CSV (4 idiomas) e a linha com `[ID:...]` no `.dialogue`.
- **Phantom Camera** (ramokz, v0.12.1.1, MIT): **em uso**. Há uma só `Camera3D` no jogo, com um `PhantomCameraHost` dentro (criados em `cena01.gd`). Duas posições de câmera (`PhantomCamera3D`): `player.cam`, atrás da Clara no braço de mola (prioridade 10, volta em 0,7 s), e `view_cam`, dos closes e cenas (prioridade 0, sobe para 20 em `_view`; desliza em 0,9 s, seno). A Clara só some quando a câmera chega ao close. `_view(pos, alvo, false)` corta seco (usado pelas fotos de `tools/captura_luz.gd`). Ideias: closes em conversa, câmera mudando de ângulo por cômodo, tremor nos sustos.
- **Instalados em 03/12/2026, ainda não usados pelo jogo** (carregam sem erro; precisou abrir o editor 3 vezes até o Godot terminar de importar):
  - **AmbientCG Material Downloader** (CC0): baixa texturas CC0 do ambientcg.com dentro do editor e monta o material; salva em `res://AmbientCG/`. Autoloads `AmbientAPI`, `AmbientParser`, `AmbientFileHandler`, `AmbientMaterialMaker` (são do editor; ficam também no jogo). Próximo uso: trocar as texturas procedurais do apartamento (passo 3 dos próximos passos).
  - **Godot Material Footsteps** (MIT): passos com som conforme o material do chão. Falta baixar os sons (Freesound CC0: salto em madeira, mármore, carpete).
  - **Spatial Audio Extended** (MIT): som 3D que mede a sala e abafa através das paredes. Copiado sem a pasta `demo` (30 MB de exemplos).
  - **Maaack's Menus Template** (MIT): menu principal, opções, pausa, créditos e tela de carregamento. Está **desligado de propósito**: ao ligar, ele abre um instalador em inglês que copia os exemplos e troca a cena inicial do jogo. Ligar só quando formos montar os menus. Precisa das pastas `plugin_updater` e `clean_copy_examples` (vieram no pacote).
- Para luz, nenhum complemento serve bem no modo Compatibility: o caminho é a luz assada do próprio Godot (LightmapGI).

## Ferramentas
- Godot 4.7.2 (padrão, não .NET), no notebook e no Vagon. Exportação web: preset "Web" em `export_presets.cfg`, sem threads.
- Blender 5.2 (no Vagon, 5.2.3): `blender -b -P art/blender/apartamento.py` regenera o apartamento.
- Fim de linha: `.gitattributes` obriga LF (o que o Godot grava), para o Git não marcar centenas de arquivos como alterados à toa.
- Blender 5.2 não traz o Pillow, que `texturas.py` usa. Sem ele, `apartamento.py` reaproveita as texturas já extraídas em `assets/models/apartamento_*.jpg`. Depois de gerar o `.glb`, se o Godot reclamar de textura antiga, apague `.godot/imported/apartamento.glb-*` e importe de novo.
- Teclas de depuração (só na versão de teste): F1 a F6 teletransportam (suíte, sala, escritório, hall, sacada, corredor do prédio), F7 zera o tempo, F8 vai para o final, **F9 alterna entre a luz noir (padrão) e a antiga**, **F10 liga e desliga o filtro de cinema** (`shaders/filme.gdshader`: granulado, vinheta, aberração de lente e pretos "lavados"), **F11 liga e desliga a luz assada** (ver `docs/ultimas-decisoes.md`).
- Fotos de comparação da luz: `Godot --path . -s tools/captura_luz.gd -- <pasta>` gera `antigo_*.png`, `noir_*.png` e `filme_*.png` (noir com filtro) nos mesmos ângulos.
- No notebook, o Godot 4.7.2 fica na Área de Trabalho, pasta `Godot4`. O projeto é 4.7 (`project.godot` já diz isso).
