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
| Narrative Manager (`Estado`) | variáveis persistentes: marcas, provas, pistas, relações, inventário; salvar e carregar | autoload `Estado` + arquivo de save | marcas soltas dentro de `cena01.gd` |
| Character System | personagens, atributos (Humanidade, Mente, Fome), modelo e animações | recurso por personagem + cena do modelo | Clara (Tripo, animada), medidores em `cena01.gd` |
| Dialogue System | falas e ramificações, lendo o `Estado` | Dialogue Manager 3 | sim (`data/dialogos/cena01.dialogue`) |
| Interaction System | objetos com verbos contextuais (examinar, pegar, usar...) | componente reutilizável `Interagivel` (nó 3D com dados) + leque de gestos | lista `inters` e funções `_a_*` em `cena01.gd`; leque e marcadores prontos |
| Scene Manager | transições, carregamento, variantes de estado do mesmo cenário | troca de cena + "estado do cenário" aplicado ao carregar | não (uma cena só) |
| Camera Director | câmeras fixas por cômodo, closes, cortes | Phantom Camera (prioridades) | parcial: câmera atrás da Clara + closes deslizando |
| Timeline / Event System | sequências cinematográficas (abertura, cutscenes) | AnimationPlayer do Godot + Dialogue Manager | não |

## Feito (03/12/2026)
- **`Estado`** (`scripts/estado.gd`, autoload): atributos da Clara, marcas, provas, pistas, inventário, relações, linhagem, testemunha, rota; `novo_jogo()`, `tem()`, `marcar()`, `pegar()`, `carrega()`, `salvar()`/`carregar()` em `user://estado.json`. A Cena 1 zera o Estado ao começar. Em `cena01.gd`, `hum`, `mente`, `fome`, `flags`, `lineage`, `witness`, `exit_route` viraram atalhos para o Estado (o resto do código não mudou).
- Próximos a separar: Interaction System (componente `Interagivel`), Camera Director (câmeras fixas por cômodo), ambiente (luz, chuva, céu) fora de `cena01.gd`, Timeline (abertura).

## Estado atual do código
Quase tudo vive em `scripts/cena01.gd` (~1100 linhas): planta, luz, objetos, ações, crise, final. Funciona, mas cada ação nova deixa o arquivo mais difícil de mexer. A proposta é **separar em módulos antes de criar as ações novas da Cena 1** (`docs/cena-01-escolhas.md`).
