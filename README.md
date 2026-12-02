# Foix Noir

Jogo noir melancólico de vampiros, ambientado na Louisiana dos dias de hoje: Baton Rouge, New Orleans e a cidade fictícia de New Foix.

Clara acorda numa cena de crime sem lembrar de nada. Para recuperar quem foi, precisa atravessar três Baronatos vampíricos e pagar o preço que Élodie, a pintora de memórias, cobra por cada quadro.

- Engine: Godot 4
- Plataformas: navegador e PC
- Design: veja [docs/notas-de-design.md](docs/notas-de-design.md)

## Como abrir o projeto
1. Baixe o **Godot 4.4.1** (versão padrão, não a .NET): https://godotengine.org/download/archive/4.4.1-stable/
2. Baixe este repositório (botão verde **Code → Download ZIP**) e descompacte.
3. Abra o Godot, clique em **Importar**, escolha o arquivo `project.godot` e depois **Executar** (F5).

Renderizador: Compatibility, que roda em notebooks sem placa de vídeo dedicada.

## Cena 1: Despertar (versão de bloqueio)
Formas simples no lugar dos modelos definitivos. A lógica completa já funciona: cronômetro de 6 minutos, ações com custo em segundos, Humanidade, Mente e Fome, monólogos, três rotas de fuga, crise com escolha cronometrada, QTE e resumo final.

**Controles:** WASD para andar · setas ou mouse para a câmera (clique para capturar o mouse) · E para interagir · Espaço ou E para avançar o texto · 1 a 9 para escolher.

## Arte (Blender)
O apartamento da Cena 1 é gerado por script no Blender 4.2: `art/blender/apartamento.py` (modelos) e `art/blender/texturas.py` (texturas procedurais). A planta fica em `data/cena01_layout.json`, lida pelo Blender para modelar e pelo Godot para as colisões.

Para regerar: `blender -b -P art/blender/apartamento.py`, que cria `assets/models/apartamento.glb`.

## Idiomas
Inglês (original), português (Brasil), espanhol e francês. O jogo pergunta o idioma ao abrir.
Todos os textos ficam em `data/i18n/textos.csv`, uma linha por fala e uma coluna por idioma. Dá para editar no Excel ou no Google Sheets, salvando como CSV UTF-8. No código, cada texto aparece como `tr("CHAVE")`.
As traduções para espanhol e francês foram feitas por IA e precisam de revisão de falante nativo antes do lançamento.
