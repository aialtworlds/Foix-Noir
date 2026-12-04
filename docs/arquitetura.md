# Arquitetura do Foix Noir (proposta, 03/12/2026)

## Princípios (do autor)
1. **Narrativa por perspectivas:** a mesma sequência pode ser vivida por personagens diferentes; o jogador descobre informações e contradições que mudam a leitura das cenas anteriores.
2. **Cenários reutilizáveis:** o mesmo ambiente serve a sequências, personagens e momentos diferentes; mudam objetos, diálogos, eventos e o estado do cenário, não a geometria.
3. **Câmeras cinematográficas:** câmeras fixas, enquadramentos controlados, planos de detalhe e cortes dirigidos. Sem sistema de câmera complexo.
4. **Interação contextual:** poucas interações reutilizáveis: examinar, pegar, utilizar, conversar, escolher, agir sob pressão.
5. **Consequências narrativas:** decisões mudam variáveis persistentes, que determinam diálogos, cenas disponíveis, comportamentos e desfechos.

## Módulos (adaptados ao Godot e ao que já existe)
| Sistema | Responsabilidade | No Godot | Já existe hoje |
|---|---|---|---|
| Narrative Manager (`Estado`) | variáveis persistentes: marcas, provas, pistas, relações, inventário; salvar e carregar | autoload `Estado` + arquivo de save | sim (`scripts/estado.gd`) |
| Character System | personagens, atributos (Humanidade, Mente, Fome), modelo e animações | recurso por personagem + cena do modelo | Clara (Tripo, animada), medidores em `cena01.gd` |
| Dialogue System | falas e ramificações, lendo o `Estado` | Dialogue Manager 3 | sim (`data/dialogos/cena01.dialogue`) |
| Interaction System | objetos com verbos contextuais (examinar, pegar, usar...) | componente reutilizável `Interagivel` (nó 3D com dados) + leque de gestos | sim: `Interacoes`, `Interagivel`, `Acao`, `Porta`; as funções `_a_*` de cada objeto continuam em `cena01.gd` |
| Ambiente | luz noir e antiga, chuva, cidade, neon, sirenes, filtro de cinema | nó `Ambiente` | sim (`scripts/ambiente.gd`) |
| Scene Manager | transições, carregamento, variantes de estado do mesmo cenário | troca de cena + "estado do cenário" aplicado ao carregar | não (uma cena só) |
| Camera Director | câmeras fixas por cômodo, closes, cortes | Phantom Camera (prioridades) | parcial: câmera atrás da Clara + closes deslizando |
| Timeline / Event System | sequências cinematográficas (abertura, cutscenes) | AnimationPlayer do Godot + Dialogue Manager | não |

## Feito (03/12/2026)
- **`Estado`** (`scripts/estado.gd`, autoload): atributos da Clara, marcas, provas, pistas, inventário, relações, linhagem, testemunha, rota; `novo_jogo()`, `tem()`, `marcar()`, `pegar()`, `carrega()`, `salvar()`/`carregar()` em `user://estado.json`. A Cena 1 zera o Estado ao começar. Em `cena01.gd`, `hum`, `mente`, `fome`, `flags`, `lineage`, `witness`, `exit_route` viraram atalhos para o Estado (o resto do código não mudou).
- **Interaction System e Ambiente (03/12/2026, no Vagon).** Só reorganização: o jogo faz exatamente o mesmo de antes (conferido com `tools/teste_cena01.gd` e com fotos antes/depois de `tools/captura_luz.gd`).
  - `scripts/interacoes.gd` (`Interacoes`, um nó na cena): guarda os pontos de interação, acha o mais perto que a Clara enxerga, desenha os marcadores, abre o leque de gestos e gasta o tempo.
  - `scripts/interagivel.gd` (`Interagivel`): um objeto ou porta, com título, raio, close de câmera e ações. É um nó 3D: mover o nó move o ponto (o Julian escondido leva o ponto junto).
  - `scripts/acao.gd` (`Acao`): uma opção do leque (rótulo, segundos, função, condição opcional).
  - `scripts/porta.gd` (`Porta`): abre, fecha, trancada.
  - `scripts/ambiente.gd` (`Ambiente`): céu, luar, abajures, persianas, neon, chuva, cidade, sirenes e filtro de cinema; `set_look()` alterna noir e antiga.
  - `scripts/formas.gd` (`Formas`): caixas, materiais, luzes e colisões por código, para qualquer script.
  - Objeto novo: uma linha em `_objetos()` de `cena01.gd` mais a função da ação. Exemplo no topo de `interagivel.gd`.
- Próximos a separar: Camera Director (câmeras fixas por cômodo) e Timeline (abertura).

## Estado atual do código
`scripts/cena01.gd` caiu de ~1100 para ~630 linhas e agora guarda só a história da cena: objetos e o que cada ação faz, tempo, sirenes, crise, pulo, final e resumo. Pronto para receber as ações novas de `docs/cena-01-escolhas.md`.
Teste automático: `godot_console --path . -s tools/teste_cena01.gd` (termina com "TESTE OK").
