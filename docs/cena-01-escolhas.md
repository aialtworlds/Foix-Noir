# Cena 1, "Despertar": escolhas, estados e consequências

Documento de design (03/12/2026). Regra de ouro do autor: **as escolhas mudam os caminhos do jogo, não são só enfeite.**
Marcado com *(proposta)* = ideia do Claude, ainda não confirmada pelo autor.

## Estrutura
1. **Abertura cinematográfica** (no espírito da abertura de Indigo Prophecy): voz da Clara (narração das falas iniciais), ela acorda na cama ao lado do corpo do Julian, se levanta, e o controle passa para o jogador.
2. **Centro de ações livres**, com o tempo correndo (barra azul → vermelho, sem números, sem mostrar quanto cada ação custa).
3. **Fuga e crise** (elevador, escada ou sacada).
4. **Consequências**, que seguem para os próximos capítulos.

## Como as ações acontecem
**Decisão do autor: a Clara sempre vai até o lugar.** Quando uma ação acontece em outro ponto (ex.: levar a roupa de cama até a lavadora), o jogo indica o destino na janelinha do canto (como a câmera de segurança) e o jogador leva a Clara até lá, carregando o que for, com o tempo correndo. Nada de elipse automática para levar coisas.

## O corpo do Julian (mistério central)
**O corpo não tem sangue nenhum** (não dá para beber) e **parece morto há meses, não há horas**. É mistério para a Clara e para a polícia. Investigar o corpo revela isso; a opção "beber" do jogo atual **sai**.

## Ações iniciais
Cada ação abre um leque de gestos com as opções dela.

| Ação | Opções | Disponível |
|---|---|---|
| Investigar o corpo | examinar (sem sangue, morto há meses), revistar bolsos *(proposta)* | sempre |
| Mover o corpo para a banheira | arrastar *(proposta: rápido, deixa trilha de sangue)* / enrolar no lençol *(proposta: lento, sem trilha, suja o lençol)* | sempre |
| Tirar a roupa de cama | pôr na lavadora do banheiro / deixar na cama / largar num canto | **só se o corpo foi movido** |
| Recuperar a bolsa | pegar *(proposta: e revistar: documento, dinheiro)* | sempre |
| Apagar os traços dela | taça de vinho com batom, digitais (maçaneta, mesa, taças), etc. | sempre |
| Limpar os rastros do corpo | limpar a trilha até o banheiro | **só se o corpo foi arrastado** *(proposta)* |
| Câmeras do apartamento | ver a gravação / apagar | sempre |
| Pinturas da sala | olhar a coleção do Julian | sempre |
| A pintura dela | o quadro da Élodie (a memória pintada, com a assinatura dela) | sempre |

Exemplo de consequência dentro da cena *(proposta)*: a lavadora some com a prova, mas faz barulho.

## Objetos (definidos pelo autor, 03/12/2026)
| Objeto | Opções | Efeito |
|---|---|---|
| **Taça de vinho com batom** | lavar / levar com ela | lavar deixa **menos** rastro; levar **não** deixa rastro, mas vira a pista de que **algo está faltando** na cena |
| **Convite** | levar com ela / deixar | *(efeito a definir)* |
| **Computador (câmeras)** | apagar a gravação / formatar o computador | só apagar: a polícia **recupera o arquivo rápido**; formatar: a polícia **não recupera neste Ato** |
| **Carrinho de limpeza** (novo, no corredor do prédio) | pegar material de limpeza | é **de onde vem o material** para limpar os rastros dela (digitais, trilha de sangue etc.): sem passar no carrinho, não dá para limpar |
| **Quadro da Élodie** | não mexer / tirar a pintura da moldura e levar | para tirar, precisa antes pegar um **abridor de cartas no escritório** |
| **Bolsa de sangue O−** (nova, na geladeira) | levar / deixar | levar: vira **consumível** (fome); deixar: a polícia acha, e é uma pista **contra o Julian**, não contra a Clara |

Isso cria **dependências de objeto**: abridor de cartas → tirar o quadro; carrinho de limpeza → limpar digitais e trilha. Combina com a regra de que a Clara sempre vai até o lugar.

## Inventário (necessário)
A Clara carrega coisas: taça, convite, pintura, abridor de cartas, bolsa de sangue, material de limpeza, bolsa dela. Precisa de um inventário simples (e de mostrar, de forma discreta, o que ela leva).

## Tipos de prova para a polícia
- **Contra a Clara:** rosto na gravação (se não formatou), digitais, taça com batom deixada, rastros, lençol na cama etc.
- **Algo faltando:** a taça levada, a pintura arrancada, a gravação apagada (mas recuperável).
- **Contra o Julian:** a bolsa de sangue O− na geladeira, e o próprio estado do corpo.

## O que o jogo precisa lembrar (estados)
- Medidores da Clara: Humanidade, Mente, Fome.
- O que ela fez (marcas): corpo examinado / bebido / movido (arrastado ou enrolado), roupa de cama (lavadora / cama / canto), bolsa, taça, digitais, rastros limpos, gravação vista / apagada, pinturas vistas.
- **Provas que ficam para a polícia** (a soma do que ela não limpou).
- **Pistas descobertas** (o que ela investigou).

## Consequências (decisão do autor: além do texto final)
1. **Procurada:** rosto na câmera, digitais, taça com batom etc. fazem a Clara ser procurada no próximo capítulo (polícia em certas áreas, pessoas que a reconhecem).
2. **Quem ajuda:** cena limpa ou suja, corpo escondido ou não, muda a confiança de certos personagens (o ex-cavaleiro, a Élodie).
3. **Pistas:** o que ela investigou (corpo, câmeras, pinturas, o quadro da Élodie) abre ou fecha linhas de investigação sobre quem apagou a memória dela.
(O autor não escolheu "polícia chega antes por barulho" como regra geral; fica só como ideia para a lavadora.)

## O que precisa ser criado
- Abertura com narração (voz: a decidir; gravação ou voz sintética gratuita).
- No cenário: lavadora no banheiro, trilha de sangue, digitais, a Clara carregando objetos, **carrinho de limpeza no corredor**, **abridor de cartas no escritório**, **bolsa de sangue O− na geladeira**, pintura removível da moldura.
- No código: tirar a ação "beber" do corpo; a fome passa a vir da bolsa de sangue.
- Leques de opções para cada ação; marcas e provas no código; resumo final que guarde tudo para o próximo capítulo.

## Pendente com o autor
- Detalhar as opções de cada ação (o autor vai continuar descrevendo).
- Efeito de levar ou deixar o convite.
- "Lavar a taça deixa menos rastro": que rastro sobra? (ex.: marca na pia, taça molhada)
- Confirmar ou trocar as propostas marcadas acima.
