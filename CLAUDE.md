# Foix Noir

Antes de qualquer coisa, leia `docs/CONTEXTO.md`: decisões, estado do projeto, próximos passos e como trabalhar com o autor.

Regras principais:
- Converse em português. Textos do jogo nascem em inglês e vão para `data/i18n/textos.csv` (EN, PT_BR, ES, FR), acessados no código com `tr("CHAVE")`.
- Direção visual: estilo noir assumido, com personagens simples e atmosfera feita pela luz e pela sombra. Nada com cara de "lego". A referência de design é `docs/referencias/elodie_tpose.png`. Compare antes de mostrar resultados.
- Sem orçamento (só recursos gratuitos) e notebook fraco (4 GB de RAM, Intel HD 4000). Veja "Hardware do autor" no CONTEXTO.md.
- Engine: Godot 4.4.1 (GL Compatibility). Arte por script no Blender 5.2 (`art/blender/`); renderizar com Cycles na CPU.
