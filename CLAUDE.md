# Foix Noir

Antes de qualquer coisa, leia `docs/CONTEXTO.md`: decisões, estado do projeto, próximos passos e como trabalhar com o autor.

Regras principais:
- Converse em português. Textos do jogo nascem em inglês e vão para `data/i18n/textos.csv` (EN, PT_BR, ES, FR), acessados no código com `tr("CHAVE")`.
- Direção visual: estilo noir assumido, com personagens simples e atmosfera feita pela luz e pela sombra. Nada com cara de "lego". A referência de design é `docs/referencias/elodie_tpose.png`. Compare antes de mostrar resultados.
- Sem orçamento (só recursos gratuitos) e notebook fraco (4 GB de RAM, Intel HD 4000). Veja "Hardware do autor" no CONTEXTO.md.
- Engine: Godot 4.7.2 (GL Compatibility). Arte por script no Blender 5.2 (`art/blender/`). No notebook, renderizar com Cycles na CPU; no Vagon (PC na nuvem com NVIDIA T4), pela placa (Cycles com OptiX).
- Dois computadores (notebook Vaio e Vagon) sincronizados pelo GitHub: baixar as novidades antes de começar. Veja `docs/ultimas-decisoes.md`.
- Teste automático da Cena 1: `godot_console --path . -s tools/teste_cena01.gd` (deve terminar com "TESTE OK").
