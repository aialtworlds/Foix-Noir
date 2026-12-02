# Foix Noir: contexto para continuar o trabalho

Leia este arquivo primeiro. Ele resume tudo o que foi decidido nas conversas com o autor.

## Como trabalhar com o autor
- Conversa em **português**. Os textos do jogo nascem em **inglês** (original) e vão para a tabela com PT-BR, ES e FR (`data/i18n/textos.csv`). Nunca escrever texto de jogo direto em português no código.
- O autor prefere **perguntas clicáveis** (opções) quando há decisões a tomar.
- **Qualidade alvo: realismo.** A referência é a imagem da Élodie que o autor enviou: foto realista, com pele, sardas e cabelo com volume. Não entregar nada com cara de boneco ou de "lego". Antes de mostrar qualquer resultado, comparar com a referência.
- Não usar uma ferramenta já reconhecida como inadequada. O MakeHuman/MPFB foi descartado para personagens.
- O autor não tem experiência em programação e usa um notebook simples (Windows). A engine é **Godot 4.4**, e o Blender roda por script.

## A história (resumo)
Noir melancólico, esperança amarga, dias de hoje, Louisiana: Baton Rouge, New Orleans e a cidade fictícia de New Foix.
- **Clara**: protagonista. Acorda numa cena de crime em Baton Rouge, ao lado de Julian Thibodeaux morto, sem memória. A memória foi apagada de propósito (o culpado ainda está em aberto; propor alternativas). A personalidade é definida pelo jogador. Tem muita narração interna noir.
- **Élodie**: vampira de New Orleans, transformada na virada dos anos 1920. Pintora talentosa e depressiva. Lê memórias e as pinta em quadros, cobrando dinheiro ou favores. Os quadros podem sair incompletos.
- **Ex-cavaleiro caído** (Baton Rouge): bode expiatório, quer limpar o nome. Mentor de Clara.
- **Barões**: Baton Rouge é decadente e festivo; New Orleans, burocrata e legalista; New Foix, velho, recluso e misterioso. Estrutura feudal, com Barão e cavaleiros.
- **Linhagens** (o autor tem mais): Etemmu (como os Capadócios), Janos (Giovanni), Andros (Gangrel + Brujah), Saparava (Malkavian + Tzimisce + Ravnos), Arcani (Tremere). Pergunta em aberto: existe conflito entre Janos e Etemmu?
- **Fraquezas**: sol, fogo, fome com perda de controle e fé verdadeira (rara).
- **Jogabilidade**: hubs como em Bloodlines e cenas de escolha como em Indigo Prophecy. Câmera alternada (terceira pessoa para explorar, primeira para examinar). Humanidade e Mente. Combate raro e pesado.

Detalhes em `docs/notas-de-design.md` e `docs/cena-01-despertar.md`.

## Estado atual
- **Cena 1, "Despertar"**, jogável: `scenes/cena01.tscn` + `scripts/cena01.gd`, `scripts/ui.gd`, `scripts/player.gd`. Tem:
  - abertura;
  - cronômetro de 6 minutos;
  - 14 interações;
  - três saídas;
  - crise com escolha cronometrada (linhagem provisória);
  - QTE;
  - resumo final.
- **Apartamento modelado no Blender por script**: `art/blender/apartamento.py` e `art/blender/texturas.py`, que geram `assets/models/apartamento.glb`. A planta compartilhada com as colisões do Godot está em `data/cena01_layout.json`.
- **Multilíngue**: `data/i18n/textos.csv` com EN, PT_BR, ES e FR, e escolha de idioma na abertura. ES e FR precisam de revisão nativa.
- **Personagens**: Clara e Julian ainda são **provisórios**, feitos de formas simples. Tentativa com MPFB descartada pela qualidade (o script `art/blender/personagens.py` fica só como referência de esqueleto Mixamo).
- **Renderizador**: hoje é o GL Compatibility, que limita o realismo. Avaliar Forward+ no PC, com Compatibility como opção para máquinas fracas.

## Próximos passos combinados
1. **Personagens realistas**: imagem para 3D (Tripo, Meshy, Rodin) a partir das referências do autor (já existe a da Élodie, em T-pose). Depois Mixamo para o esqueleto e as animações, e integração no Godot.
2. **Texturas fotográficas** (Poly Haven, ambientCG) no lugar das procedurais do apartamento, com mapas de normal e rugosidade.
3. **Iluminação e renderizador** de maior qualidade.
4. **Pasta de assets no computador do autor**: `Foix Noir/` na Área de Trabalho, com as subpastas
   `01_referencias, 02_personagens, 03_animacoes, 04_texturas, 05_sons, 06_musica, 07_fontes, 08_creditos`.
5. **Sons** (Freesound, CC0): chuva no vidro, chuva aberta, trovão, sirene, salto alto em madeira e em mármore, elevador, cidade à noite, sussurro. Também um jazz noir com trompete.

## Ferramentas
- Godot 4.4.1 (padrão, não .NET). Exportação web: preset "Web" em `export_presets.cfg`, sem threads.
- Blender 4.2: `blender -b -P art/blender/apartamento.py` regenera o apartamento.
- Teclas de depuração (só na versão de teste): F1 a F6 teletransportam entre os cômodos, F7 zera o tempo, F8 vai para o final.
