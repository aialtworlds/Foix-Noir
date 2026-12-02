"""Tabela de textos da Cena 1 (fonte: inglês). Gera data/i18n/textos.csv para o Godot.
Uso único (migração): python tools/i18n_cena01.py --aplicar  troca os textos em PT do código por tr("CHAVE").
Depois disso, edite os textos direto no CSV (uma coluna por idioma)."""
import csv, os, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# (chave, inglês [original], português, espanhol, francês)
T = [
 ("INTRO_1", "They say your life flashes before your eyes when you die.", "Dizem que a gente vê a vida passar diante dos olhos quando morre.", "Dicen que, cuando uno muere, ve pasar su vida ante sus ojos.", "On dit qu'on voit sa vie défiler au moment de mourir."),
 ("INTRO_2", "I saw nothing. I woke up to the rain... and the taste of someone in my mouth.", "Eu não vi nada. Acordei com a chuva... e com o gosto de alguém na boca.", "Yo no vi nada. Desperté con la lluvia... y con el sabor de alguien en la boca.", "Je n'ai rien vu. Je me suis réveillée sous la pluie... avec le goût de quelqu'un dans la bouche."),
 ("INTRO_3", "He's lying next to me. Eyes open, staring at a ceiling he can't see anymore.", "Ele está deitado ao meu lado. Olhos abertos, olhando um teto que não vê mais.", "Está tendido a mi lado. Con los ojos abiertos, mirando un techo que ya no ve.", "Il est allongé à côté de moi. Les yeux ouverts, fixant un plafond qu'il ne voit plus."),
 ("INTRO_4", "Through the wall, a neighbor is shouting into a phone: \"A fight, yes, in the penthouse. Send someone.\"", "Do outro lado da parede, um vizinho grita ao telefone: \"Uma briga, sim, na cobertura. Mandem alguém.\"", "Al otro lado de la pared, un vecino grita al teléfono: \"Una pelea, sí, en el ático. Manden a alguien.\"", "De l'autre côté du mur, un voisin crie au téléphone : « Une bagarre, oui, au dernier étage. Envoyez quelqu'un. »"),
 ("INTRO_5", "Six minutes. Maybe less.", "Seis minutos. Talvez menos.", "Seis minutos. Quizá menos.", "Six minutes. Peut-être moins."),
 ("START_1", "First rule of waking up next to a dead man: don't scream.", "Primeira regra de quem acorda ao lado de um morto: não grite.", "Primera regla cuando despiertas junto a un muerto: no grites.", "Première règle quand on se réveille à côté d'un mort : ne pas crier."),
 ("START_2", "Second: find out who you are before someone else decides it for you.", "Segunda: descubra quem você é antes que outra pessoa decida isso por você.", "Segunda: descubre quién eres antes de que otro lo decida por ti.", "Deuxième : découvrir qui l'on est avant que quelqu'un d'autre ne le décide à notre place."),
 ("HINT", "WASD: move   ·   Arrows or mouse: camera (click to capture)   ·   E: interact   ·   Every action costs seconds", "WASD: andar   ·   Setas ou mouse: câmera (clique para capturar)   ·   E: interagir   ·   Cada ação custa segundos", "WASD: moverse   ·   Flechas o ratón: cámara (clic para capturar)   ·   E: interactuar   ·   Cada acción cuesta segundos", "ZQSD : se déplacer   ·   Flèches ou souris : caméra (clic pour capturer)   ·   E : interagir   ·   Chaque action coûte des secondes"),
 ("SIRENS", "Red and blue lights paint the ceiling. The sirens have stopped downstairs.", "Luzes vermelhas e azuis pintam o teto. As sirenes pararam lá embaixo.", "Luces rojas y azules pintan el techo. Las sirenas se han detenido abajo.", "Des lumières rouges et bleues peignent le plafond. Les sirènes se sont tues en bas."),
 ("BUSY", "— %d seconds —", "— %d segundos —", "— %d segundos —", "— %d secondes —"),
 ("ZONE_SALA", "The party died before I did. Half-empty glasses, chairs out of place, jazz nobody's listening to anymore.", "A festa morreu antes de mim. Taças pela metade, cadeiras fora do lugar, um jazz que ninguém mais escuta.", "La fiesta murió antes que yo. Copas a medias, sillas fuera de lugar, un jazz que ya nadie escucha.", "La fête est morte avant moi. Des verres à moitié vides, des chaises renversées, un jazz que plus personne n'écoute."),
 ("ZONE_ESCRITORIO", "The study of a man who kept his secrets on paper. The most dangerous kind.", "O escritório de um homem que guardava segredos em papel. Os mais perigosos.", "El despacho de un hombre que guardaba secretos en papel. Los más peligrosos.", "Le bureau d'un homme qui gardait ses secrets sur papier. Les plus dangereux."),
 ("ZONE_HALL", "The way out. An elevator, a service stairwell. Neither one looks safe.", "A saída. Um elevador, uma escada de serviço. Nenhum dos dois parece seguro.", "La salida. Un ascensor, una escalera de servicio. Ninguno parece seguro.", "La sortie. Un ascenseur, un escalier de service. Aucun des deux n'a l'air sûr."),
 ("ZONE_SACADA_1", "Cold rain on my face. I should feel cold. I don't.", "Chuva fria no rosto. Eu deveria sentir frio. Não sinto.", "Lluvia fría en la cara. Debería sentir frío. No lo siento.", "Une pluie froide sur mon visage. Je devrais avoir froid. Je n'ai pas froid."),
 ("ZONE_SACADA_2", "Down below, Baton Rouge glows like a wound that won't close.", "Lá embaixo, Baton Rouge brilha como uma ferida que não fecha.", "Allá abajo, Baton Rouge brilla como una herida que no cierra.", "En bas, Baton Rouge brille comme une plaie qui ne se referme pas."),
 ("EXAM_1", "His wallet says Julian Thibodeaux. His business card says \"collector.\" Early forties, tie loosened like a man expecting a long night.", "A carteira diz Julian Thibodeaux. O cartão de visitas diz \"colecionador\". Quarenta e poucos anos, gravata afrouxada de quem esperava uma noite longa.", "La cartera dice Julian Thibodeaux. La tarjeta de visita dice \"coleccionista\". Cuarenta y pocos, la corbata aflojada de quien esperaba una noche larga.", "Le portefeuille dit Julian Thibodeaux. La carte de visite dit « collectionneur ». La quarantaine, la cravate desserrée de celui qui s'attendait à une longue nuit."),
 ("EXAM_2", "Two marks on his neck. Small, clean, precise. Nobody dies like this by accident.", "Duas marcas no pescoço. Pequenas, limpas, precisas. Ninguém morre assim por acidente.", "Dos marcas en el cuello. Pequeñas, limpias, precisas. Nadie muere así por accidente.", "Deux marques dans le cou. Petites, nettes, précises. Personne ne meurt comme ça par accident."),
 ("EXAM_3", "The worst part is I know exactly what they are.", "O pior é que eu sei exatamente o que elas são.", "Lo peor es que sé exactamente lo que son.", "Le pire, c'est que je sais exactement ce que c'est."),
 ("DRINK_1", "I tell myself it's just to understand. A lie.", "Digo a mim mesma que é só para entender. Mentira.", "Me digo que es solo para entender. Mentira.", "Je me dis que c'est seulement pour comprendre. Mensonge."),
 ("DRINK_2", "His blood is cold and thick, and it's still the best thing I've ever tasted. That I can remember, anyway.", "O sangue dele está frio e espesso, e mesmo assim é a melhor coisa que já provei. Pelo menos que eu lembre.", "Su sangre está fría y espesa, y aun así es lo mejor que he probado. Al menos, que yo recuerde.", "Son sang est froid et épais, et c'est pourtant la meilleure chose que j'aie jamais goûtée. Du moins, dont je me souvienne."),
 ("DRINK_3", "When I stop, my hands are steady for the first time tonight. I hate that.", "Quando paro, minhas mãos estão firmes pela primeira vez esta noite. Odeio isso.", "Cuando paro, mis manos están firmes por primera vez esta noche. Odio eso.", "Quand je m'arrête, mes mains sont fermes pour la première fois de la nuit. Je déteste ça."),
 ("HIDE_1", "He weighs more dead than he should have alive. Or I'm the one who got stronger.", "Ele pesa mais morto do que deveria pesar vivo. Ou eu é que estou mais forte.", "Pesa más muerto de lo que debería pesar vivo. O soy yo la que está más fuerte.", "Il pèse plus lourd mort qu'il ne devrait vivant. Ou c'est moi qui suis plus forte."),
 ("HIDE_2", "The shower curtain closes like an eyelid.", "A cortina do box fecha como uma pálpebra.", "La cortina de la ducha se cierra como un párpado.", "Le rideau de douche se referme comme une paupière."),
 ("SHEET_1", "I roll up the sheet like folding a flag after a funeral.", "Enrolo o lençol como quem dobra uma bandeira depois do enterro.", "Enrollo la sábana como quien dobla una bandera después del entierro.", "J'enroule le drap comme on plie un drapeau après l'enterrement."),
 ("SHEET_2", "Too much blood for one person. Either he bled a lot, or it wasn't all his.", "Sangue demais para uma pessoa só. Ou ele sangrou muito, ou não era só dele.", "Demasiada sangre para una sola persona. O sangró mucho, o no era solo suya.", "Trop de sang pour une seule personne. Soit il a beaucoup saigné, soit tout n'était pas à lui."),
 ("BAG_1", "A small black purse. Expensive. Inside: red lipstick, loose cash, no ID.", "Uma bolsa pequena, preta, cara. Dentro: batom vermelho, dinheiro trocado, nenhum documento.", "Un bolso pequeño, negro, caro. Dentro: pintalabios rojo, algo de dinero suelto, ningún documento.", "Un petit sac noir, cher. Dedans : un rouge à lèvres, de la monnaie, aucun papier."),
 ("BAG_2", "And a phone. Dead. Like me.", "E um celular. Morto. Como eu.", "Y un móvil. Muerto. Como yo.", "Et un téléphone. Mort. Comme moi."),
 ("BAG_3", "If anything here has answers, its battery is dead.", "Se alguém aqui tem respostas, está sem bateria.", "Si algo aquí tiene respuestas, se ha quedado sin batería.", "Si quelque chose ici a des réponses, sa batterie est à plat."),
 ("MIRROR_1", "A pale woman stares back at me. Dark hair, wine-red dress, a smear of lipstick at the corner of her mouth.", "Uma mulher pálida me encara de volta. Cabelo escuro, vestido vinho, um borrão de batom no canto da boca.", "Una mujer pálida me devuelve la mirada. Pelo oscuro, vestido color vino, un borrón de carmín en la comisura.", "Une femme pâle me fixe en retour. Cheveux sombres, robe bordeaux, une trace de rouge au coin des lèvres."),
 ("MIRROR_2", "I open my mouth. The canines are longer than they should be. Sharp as a promise.", "Abro a boca. Os caninos estão mais longos do que deveriam. Afiados como uma promessa.", "Abro la boca. Los colmillos son más largos de lo que deberían. Afilados como una promesa.", "J'ouvre la bouche. Les canines sont plus longues qu'elles ne devraient. Acérées comme une promesse."),
 ("MIRROR_3", "I would have liked her. I would have been afraid of her, too.", "Eu teria gostado dela. Teria tido medo dela também.", "Me habría caído bien. También me habría dado miedo.", "Je l'aurais aimée. J'en aurais eu peur, aussi."),
 ("PULSE_1", "Two fingers on my neck. I wait.", "Dois dedos no pescoço. Espero.", "Dos dedos en el cuello. Espero.", "Deux doigts sur ma gorge. J'attends."),
 ("PULSE_2", "Nothing. My skin is as cold as the marble sink.", "Nada. A pele está fria como o mármore da pia.", "Nada. La piel está fría como el mármol del lavabo.", "Rien. Ma peau est froide comme le marbre du lavabo."),
 ("PULSE_3", "Dead, then. But the dead shouldn't be hungry.", "Morta, então. Mas morta não deveria ter fome.", "Muerta, entonces. Pero los muertos no deberían tener hambre.", "Morte, donc. Mais les morts ne devraient pas avoir faim."),
 ("GLASS_1", "A glass with the exact print of my lips. Whoever drank from it still had a name.", "Uma taça com a marca exata da minha boca. Quem bebeu aqui ainda tinha um nome.", "Una copa con la marca exacta de mi boca. Quien bebió de ella aún tenía nombre.", "Un verre avec l'empreinte exacte de mes lèvres. Celle qui y a bu avait encore un nom."),
 ("GLASS_BAG", "Into the purse it goes.", "Guardo na bolsa.", "La guardo en el bolso.", "Je le glisse dans le sac."),
 ("GLASS_NOBAG", "I tuck it into my dress. Elegance is for people with time.", "Escondo no decote. Elegância é para quem tem tempo.", "La escondo en el escote. La elegancia es para quien tiene tiempo.", "Je le cache dans mon décolleté. L'élégance, c'est pour ceux qui ont le temps."),
 ("INV_1", "Heavy paper, gold lettering: \"An evening in honor of the Baron. Dark attire. Absolute discretion.\"", "Papel grosso, letras douradas: \"Uma noite em honra ao Barão. Traje escuro. Discrição absoluta.\"", "Papel grueso, letras doradas: \"Una noche en honor al Barón. Etiqueta oscura. Discreción absoluta.\"", "Papier épais, lettres dorées : « Une soirée en l'honneur du Baron. Tenue sombre. Discrétion absolue. »"),
 ("INV_2", "Baron. Of what? The word smells of something old.", "Barão. De quê? A palavra tem cheiro de coisa antiga.", "Barón. ¿De qué? La palabra huele a algo antiguo.", "Baron. De quoi ? Le mot sent les choses anciennes."),
 ("PAINT_1", "A woman seen from behind, in the rain, in a wine-red dress. My dress.", "Uma mulher de costas, na chuva, num vestido vinho. O meu vestido.", "Una mujer de espaldas, bajo la lluvia, con un vestido color vino. Mi vestido.", "Une femme de dos, sous la pluie, dans une robe bordeaux. Ma robe."),
 ("PAINT_2", "Someone painted me leaving. Maybe that's what I did my whole life.", "Alguém me pintou indo embora. Talvez seja isso que eu fiz a vida inteira.", "Alguien me pintó yéndome. Quizá eso es lo que hice toda mi vida.", "Quelqu'un m'a peinte en train de partir. C'est peut-être ce que j'ai fait toute ma vie."),
 ("PAINT_3", "In the corner, in dark paint: \"Élodie. New Orleans.\"", "No canto, em tinta escura: \"Élodie. New Orleans.\"", "En la esquina, con pintura oscura: \"Élodie. New Orleans.\"", "Dans le coin, à la peinture sombre : « Élodie. New Orleans. »"),
 ("COLL_1", "Dozens of paintings. Julian collected beautiful, expensive things.", "Dezenas de quadros. Julian colecionava coisas bonitas e caras.", "Decenas de cuadros. Julian coleccionaba cosas bellas y caras.", "Des dizaines de tableaux. Julian collectionnait les belles choses qui coûtent cher."),
 ("COLL_2", "I was probably one of them.", "Eu provavelmente era uma delas.", "Yo probablemente era una de ellas.", "J'en faisais sans doute partie."),
 ("MUSIC_1", "The jazz dies in the middle of a trumpet solo.", "O jazz morre no meio de um solo de trompete.", "El jazz muere en mitad de un solo de trompeta.", "Le jazz meurt au milieu d'un solo de trompette."),
 ("MUSIC_2", "The silence is worse. Now I can hear the city, and the city is coming.", "O silêncio é pior. Agora dá para ouvir a cidade, e a cidade está vindo.", "El silencio es peor. Ahora se oye la ciudad, y la ciudad viene hacia aquí.", "Le silence est pire. Maintenant j'entends la ville, et la ville arrive."),
 ("REC_1", "Hallway camera, 10:40 p.m. A woman walks in on Julian's arm. Laughing. Wine-red dress.", "Câmera do hall, 22:40. Uma mulher entra de braço com Julian. Rindo. Vestido vinho.", "Cámara del vestíbulo, 22:40. Una mujer entra del brazo de Julian. Riendo. Vestido color vino.", "Caméra du hall, 22 h 40. Une femme entre au bras de Julian. Elle rit. Robe bordeaux."),
 ("REC_2", "It's me. Alive, flushed, laughing at some joke I'll never remember.", "Sou eu. Viva, corada, rindo de alguma piada que nunca vou lembrar.", "Soy yo. Viva, sonrojada, riéndome de algún chiste que nunca recordaré.", "C'est moi. Vivante, les joues roses, riant d'une blague dont je ne me souviendrai jamais."),
 ("REC_3", "She was laughing. I don't remember ever laughing.", "Ela ria. Eu não lembro de ter rido nunca.", "Ella reía. Yo no recuerdo haber reído nunca.", "Elle riait. Je ne me souviens pas d'avoir jamais ri."),
 ("ERASE_1", "Select all. Delete. Confirm.", "Selecionar tudo. Excluir. Confirmar.", "Seleccionar todo. Eliminar. Confirmar.", "Tout sélectionner. Supprimer. Confirmer."),
 ("ERASE_2", "It's strange, erasing the only proof I was ever happy.", "É estranho apagar a única prova de que um dia eu fui feliz.", "Es extraño borrar la única prueba de que alguna vez fui feliz.", "C'est étrange d'effacer la seule preuve que j'ai été heureuse un jour."),
 ("NOTE_1", "Julian's handwriting is elegant and hurried.", "A letra de Julian é elegante e apressada.", "La letra de Julian es elegante y apresurada.", "L'écriture de Julian est élégante et pressée."),
 ("NOTE_2", "\"Buy É.'s portrait at any price. The girl in the painting was here. She doesn't remember me.\"", "\"Comprar o retrato de É. a qualquer preço. A moça do quadro esteve aqui. Ela não lembra de mim.\"", "\"Comprar el retrato de É. a cualquier precio. La chica del cuadro estuvo aquí. No se acuerda de mí.\"", "« Acheter le portrait d'É. à n'importe quel prix. La fille du tableau est venue ici. Elle ne se souvient pas de moi. »"),
 ("NOTE_3", "Doesn't remember me. Did he write that before or after I forgot?", "Não lembra de mim. Ele escreveu isso antes ou depois de eu esquecer?", "No se acuerda de mí. ¿Lo escribió antes o después de que yo olvidara?", "Ne se souvient pas de moi. Il a écrit ça avant ou après que j'oublie ?"),
 ("BUSY_STAIRS", "Six flights of service stairs", "Seis andares de escada de serviço", "Seis pisos de escalera de servicio", "Six étages d'escalier de service"),
 ("BUSY_ELEV", "The elevator goes down far too slowly", "O elevador desce devagar demais", "El ascensor baja demasiado despacio", "L'ascenseur descend beaucoup trop lentement"),
 ("CR_DOOR_1", "In the service lobby, the night doorman looks up from his phone. An old man with white hair.", "No saguão de serviço, o porteiro noturno ergue os olhos do celular. Um senhor de cabelo branco.", "En el vestíbulo de servicio, el portero de noche levanta la vista del móvil. Un señor de pelo blanco.", "Dans le hall de service, le portier de nuit lève les yeux de son téléphone. Un vieil homme aux cheveux blancs."),
 ("CR_DOOR_2", "\"Miss? Didn't you go up with Mr. Thibodeaux?\" He recognizes me. He'll remember.", "\"Moça? A senhora não tinha subido com o seu Thibodeaux?\" Ele me reconhece. Ele vai lembrar.", "\"¿Señorita? ¿No había subido usted con el señor Thibodeaux?\" Me reconoce. Se acordará.", "« Mademoiselle ? Vous n'étiez pas montée avec M. Thibodeaux ? » Il me reconnaît. Il s'en souviendra."),
 ("CR_COP_1", "The elevator doors open on the ground floor. A young cop, soaked, hand on his holster.", "As portas do elevador se abrem no térreo. Um policial jovem, encharcado, mão no coldre.", "Las puertas del ascensor se abren en la planta baja. Un policía joven, empapado, con la mano en la funda.", "Les portes de l'ascenseur s'ouvrent au rez-de-chaussée. Un jeune policier, trempé, la main sur son étui."),
 ("CR_COP_2", "\"Ma'am, stop right there. You coming down from the penthouse?\"", "\"Senhora, parada aí. Desceu da cobertura?\"", "\"Señora, quieta ahí. ¿Baja usted del ático?\"", "« Madame, ne bougez plus. Vous descendez du dernier étage ? »"),
 ("CR_CAUGHT_1", "Too late. The elevator doors open onto the hall. Boots on marble.", "Tarde demais. As portas do elevador se abrem no hall. Botas no mármore.", "Demasiado tarde. Las puertas del ascensor se abren en el vestíbulo. Botas sobre el mármol.", "Trop tard. Les portes de l'ascenseur s'ouvrent sur le hall. Des bottes sur le marbre."),
 ("CR_CAUGHT_2", "\"Baton Rouge Police! Nobody move!\"", "\"Polícia de Baton Rouge! Ninguém se mexe!\"", "\"¡Policía de Baton Rouge! ¡Que nadie se mueva!\"", "« Police de Baton Rouge ! Personne ne bouge ! »"),
 ("OPT_ANDROS", "Lunge and get him out of the way   [Andros]", "Avançar e tirá-lo do caminho   [Andros]", "Abalanzarme y quitarlo de en medio   [Andros]", "Me jeter sur lui et l'écarter   [Andros]"),
 ("OPT_SAPARAVA", "Stare at him until he doubts his own eyes   [Saparava]", "Encará-lo até ele duvidar do que vê   [Saparava]", "Mirarlo fijamente hasta que dude de lo que ve   [Saparava]", "Le fixer jusqu'à ce qu'il doute de ce qu'il voit   [Saparava]"),
 ("OPT_ARCANI", "Command \"forget\" in a voice that isn't mine   [Arcani]", "Ordenar \"esqueça\" com uma voz que não é minha   [Arcani]", "Ordenar \"olvida\" con una voz que no es mía   [Arcani]", "Ordonner « oublie » d'une voix qui n'est pas la mienne   [Arcani]"),
 ("OPT_ETEMMU", "Listen to the dead man upstairs whisper the way out   [Etemmu]", "Ouvir o morto lá em cima sussurrar o caminho livre   [Etemmu]", "Escuchar al muerto de arriba susurrar el camino libre   [Etemmu]", "Écouter le mort, là-haut, murmurer le chemin libre   [Etemmu]"),
 ("OPT_JANOS_BAG", "Smile and offer him the cash from the purse   [Janos]", "Sorrir e oferecer o dinheiro da bolsa   [Janos]", "Sonreír y ofrecerle el dinero del bolso   [Janos]", "Sourire et lui offrir l'argent du sac   [Janos]"),
 ("OPT_JANOS", "Smile and offer him a deal   [Janos]", "Sorrir e oferecer um acordo   [Janos]", "Sonreír y ofrecerle un trato   [Janos]", "Sourire et lui proposer un marché   [Janos]"),
 ("OPT_JUMP", "Run for the balcony and jump", "Correr para a sacada e saltar", "Correr al balcón y saltar", "Courir vers le balcon et sauter"),
 ("DECIDE", "Decide. Now.", "Decida. Agora.", "Decide. Ahora.", "Décide. Maintenant."),
 ("FREEZE_1", "I freeze. He looks at me, I look back, and for one endless second neither of us is anything at all.", "Eu congelo. Ele me olha, eu olho de volta, e por um segundo eterno nenhum de nós é nada.", "Me congelo. Él me mira, yo lo miro, y durante un segundo eterno ninguno de los dos es nada.", "Je me fige. Il me regarde, je le regarde, et pendant une seconde éternelle aucun de nous n'est rien."),
 ("FREEZE_2", "Then I run. He'll remember my face for the rest of his life.", "Depois eu corro. Ele vai lembrar do meu rosto pelo resto da vida.", "Después corro. Recordará mi cara el resto de su vida.", "Puis je cours. Il se souviendra de mon visage toute sa vie."),
 ("R_ANDROS_1", "I don't remember deciding. One moment he's in front of me; the next he's on the floor, groaning, and I'm already out on the street.", "Não lembro de decidir. Num instante ele está na minha frente; no outro, está no chão, gemendo, e eu já estou na rua.", "No recuerdo haberlo decidido. En un instante está frente a mí; al siguiente, en el suelo, gimiendo, y yo ya estoy en la calle.", "Je ne me souviens pas d'avoir décidé. Un instant il est devant moi, l'instant d'après il est au sol, gémissant, et je suis déjà dans la rue."),
 ("R_ANDROS_2", "My hands aren't shaking. They should be.", "Minhas mãos não tremem. Deveriam.", "Mis manos no tiemblan. Deberían.", "Mes mains ne tremblent pas. Elles devraient."),
 ("R_SAPARAVA_1", "I smile, and the smile isn't mine. His eyes waver, searching for something that isn't there.", "Eu sorrio, e o sorriso não é meu. Os olhos dele vacilam, procurando algo que não está ali.", "Sonrío, y la sonrisa no es mía. Sus ojos vacilan, buscando algo que no está ahí.", "Je souris, et ce sourire n'est pas le mien. Ses yeux vacillent, cherchant quelque chose qui n'est pas là."),
 ("R_SAPARAVA_2", "By the time he blinks, I'm gone. He'll swear he saw a ghost.", "Quando ele pisca, eu já fui embora. Ele vai jurar que viu um fantasma.", "Cuando parpadea, ya me he ido. Jurará que vio un fantasma.", "Quand il cligne des yeux, je suis déjà partie. Il jurera avoir vu un fantôme."),
 ("R_ARCANI_1", "\"Forget.\" The word comes out tasting of iron.", "\"Esqueça.\" A palavra sai com gosto de ferro.", "\"Olvida.\" La palabra sale con sabor a hierro.", "« Oublie. » Le mot a un goût de fer."),
 ("R_ARCANI_2", "He obeys like a man falling asleep on his feet. I walk out the front door.", "Ele obedece como quem cai no sono em pé. Saio pela porta da frente.", "Obedece como quien se duerme de pie. Salgo por la puerta principal.", "Il obéit comme on s'endort debout. Je sors par la grande porte."),
 ("R_ETEMMU_1", "A cold voice from upstairs whispers in my ear: \"Left. Through the garage.\"", "Uma voz fria, vinda de cima, sussurra no meu ouvido: \"À esquerda. Pela garagem.\"", "Una voz fría, desde arriba, me susurra al oído: \"A la izquierda. Por el garaje.\"", "Une voix froide, venue d'en haut, me murmure à l'oreille : « À gauche. Par le garage. »"),
 ("R_ETEMMU_2", "Julian. I take orders from a dead man, and the dead man is right.", "Julian. Eu obedeço a um morto, e o morto tem razão.", "Julian. Obedezco a un muerto, y el muerto tiene razón.", "Julian. J'obéis à un mort, et le mort a raison."),
 ("R_JANOS_BAG", "\"You never saw me.\" Crumpled bills change hands.", "\"O senhor nunca me viu.\" Notas amassadas trocam de mão.", "\"Usted nunca me vio.\" Unos billetes arrugados cambian de mano.", "« Vous ne m'avez jamais vue. » Des billets froissés changent de main."),
 ("R_JANOS", "\"Nobody needs to know anything. Everybody wins.\" He hesitates, and hesitating is already saying yes.", "\"Ninguém precisa saber de nada. Todo mundo ganha.\" Ele hesita, e hesitar já é aceitar.", "\"Nadie tiene por qué saber nada. Todos ganamos.\" Duda, y dudar ya es aceptar.", "« Personne n'a besoin de savoir. Tout le monde y gagne. » Il hésite, et hésiter, c'est déjà accepter."),
 ("R_JANOS_2", "Everything has a price. I know that better than I should.", "Tudo tem preço. Sei disso melhor do que deveria.", "Todo tiene un precio. Lo sé mejor de lo que debería.", "Tout a un prix. Je le sais mieux que je ne le devrais."),
 ("JUMP_1", "Twenty feet to the fire escape next door. The rain makes everything slick.", "Seis metros até a escada de incêndio do prédio vizinho. A chuva deixa tudo escorregadio.", "Seis metros hasta la escalera de incendios del edificio de al lado. La lluvia lo vuelve todo resbaladizo.", "Six mètres jusqu'à l'escalier de secours de l'immeuble voisin. La pluie rend tout glissant."),
 ("JUMP_2", "A living person wouldn't try this.", "Uma pessoa viva não tentaria isso.", "Una persona viva no intentaría esto.", "Une personne vivante n'essaierait pas."),
 ("QTE_JUMP", "JUMP", "SALTE", "SALTA", "SAUTE"),
 ("JUMP_OK", "I land on the wet iron with a crack that should have broken something in me. It didn't.", "Aterrisso no ferro molhado com um estalo que deveria ter quebrado algo em mim. Não quebrou.", "Aterrizo en el hierro mojado con un chasquido que debería haberme roto algo. No lo hizo.", "J'atterris sur le fer mouillé avec un craquement qui aurait dû briser quelque chose en moi. Rien ne s'est brisé."),
 ("JUMP_FAIL_1", "My fingers slip. The world spins.", "Meus dedos escorregam. O mundo gira.", "Mis dedos resbalan. El mundo gira.", "Mes doigts glissent. Le monde tourne."),
 ("JUMP_FAIL_2", "I hit the alley asphalt. Something snaps. I get up anyway, and that's what scares me most.", "Bato no asfalto do beco. Algo estala. Levanto mesmo assim, e isso é o que mais me assusta.", "Golpeo el asfalto del callejón. Algo cruje. Me levanto de todos modos, y eso es lo que más me asusta.", "Je heurte le bitume de la ruelle. Quelque chose craque. Je me relève quand même, et c'est ce qui me fait le plus peur."),
 ("END_1", "Baton Rouge rain doesn't wash anything away. It just spreads it around.", "A chuva de Baton Rouge não lava nada. Só espalha.", "La lluvia de Baton Rouge no lava nada. Solo lo esparce.", "La pluie de Baton Rouge ne lave rien. Elle étale."),
 ("END_CLEAN", "I got out clean. Almost. Clean is a word I'm not sure fits me anymore.", "Saí limpa. Ou quase. Limpa é uma palavra que não sei se ainda me serve.", "Salí limpia. O casi. Limpia es una palabra que no sé si todavía me sirve.", "Je suis sortie propre. Presque. Propre, c'est un mot qui ne me va peut-être plus."),
 ("END_SOME", "I left pieces of myself up there. Someone will put them together.", "Deixei pedaços de mim lá em cima. Alguém vai juntá-los.", "Dejé pedazos de mí allá arriba. Alguien los juntará.", "J'ai laissé des morceaux de moi là-haut. Quelqu'un finira par les rassembler."),
 ("END_MANY", "I left behind a trail a blind man could follow.", "Deixei para trás uma trilha que até um cego seguiria.", "Dejé atrás un rastro que hasta un ciego seguiría.", "J'ai laissé derrière moi une piste qu'un aveugle pourrait suivre."),
 ("END_ELODIE", "Élodie. New Orleans. It's all I have. It's more than I had when I woke up.", "Élodie. New Orleans. É tudo o que eu tenho. É mais do que eu tinha quando acordei.", "Élodie. New Orleans. Es todo lo que tengo. Es más de lo que tenía al despertar.", "Élodie. New Orleans. C'est tout ce que j'ai. C'est plus que ce que j'avais en me réveillant."),
 ("END_NOTHING", "No name. No direction. Just hunger.", "Não tenho nome, nem rumo. Só fome.", "No tengo nombre, ni rumbo. Solo hambre.", "Ni nom, ni direction. Seulement la faim."),
 ("POL_FACE", "Your face, on the building's cameras.", "Seu rosto, nas câmeras do prédio.", "Tu cara, en las cámaras del edificio.", "Ton visage, sur les caméras de l'immeuble."),
 ("POL_BAG", "Your purse and phone, left by the bed.", "Sua bolsa e seu celular, esquecidos perto da cama.", "Tu bolso y tu móvil, olvidados junto a la cama.", "Ton sac et ton téléphone, oubliés près du lit."),
 ("POL_GLASS", "A glass with your lipstick and your DNA.", "Uma taça com o seu batom e o seu DNA.", "Una copa con tu carmín y tu ADN.", "Un verre avec ton rouge à lèvres et ton ADN."),
 ("POL_BODY", "The body in plain sight, with marks that will make headlines.", "O corpo exposto, com marcas que vão virar manchete.", "El cuerpo a la vista, con marcas que serán titular.", "Le corps exposé, avec des marques qui feront les gros titres."),
 ("POL_SHEET", "A sheet soaked in blood.", "Um lençol encharcado de sangue.", "Una sábana empapada de sangre.", "Un drap imbibé de sang."),
 ("POL_WITNESS", "A witness who saw you leave.", "Uma testemunha que viu você sair.", "Un testigo que te vio salir.", "Un témoin qui t'a vue partir."),
 ("F_EXAM", "The dead man is Julian Thibodeaux, a collector.", "O morto se chama Julian Thibodeaux, colecionador.", "El muerto se llama Julian Thibodeaux, coleccionista.", "Le mort s'appelle Julian Thibodeaux, collectionneur."),
 ("F_FANGS", "She has fangs.", "Ela tem presas.", "Tiene colmillos.", "Elle a des crocs."),
 ("F_PULSE", "She has no pulse.", "Ela não tem pulso.", "No tiene pulso.", "Elle n'a pas de pouls."),
 ("F_INV", "The party was \"in honor of the Baron.\"", "A festa era \"em honra ao Barão\".", "La fiesta era \"en honor al Barón\".", "La fête était « en l'honneur du Baron »."),
 ("F_PAINT", "A painting by Élodie, of New Orleans, shows Clara from behind.", "Um quadro de Élodie, de New Orleans, mostra Clara de costas.", "Un cuadro de Élodie, de New Orleans, muestra a Clara de espaldas.", "Un tableau d'Élodie, de New Orleans, montre Clara de dos."),
 ("F_REC", "She arrived at the party alive at 10:40 p.m., on Julian's arm.", "Ela chegou viva à festa, às 22:40, de braço com Julian.", "Llegó viva a la fiesta a las 22:40, del brazo de Julian.", "Elle est arrivée vivante à la fête à 22 h 40, au bras de Julian."),
 ("F_NOTE", "Julian already knew her, and knew she didn't remember him.", "Julian já a conhecia, e sabia que ela não lembrava dele.", "Julian ya la conocía, y sabía que ella no lo recordaba.", "Julian la connaissait déjà, et savait qu'elle ne se souvenait pas de lui."),
 ("ROUTE_STAIRS", "service stairs", "escada de serviço", "escalera de servicio", "escalier de service"),
 ("ROUTE_ELEV", "elevator", "elevador", "ascensor", "ascenseur"),
 ("ROUTE_JUMP", "balcony jump", "salto da sacada", "salto desde el balcón", "saut depuis le balcon"),
 ("ROUTE_CAUGHT", "cornered by the police", "cercada pela polícia", "acorralada por la policía", "cernée par la police"),
 ("SUM_TITLE", "End of Scene 1: Awakening", "Fim da Cena 1: Despertar", "Fin de la Escena 1: Despertar", "Fin de la scène 1 : Réveil"),
 ("SUM_POLICE", "What the police know", "O que a polícia sabe", "Lo que sabe la policía", "Ce que sait la police"),
 ("SUM_NOTHING", "Nothing. For now.", "Nada. Por enquanto.", "Nada. Por ahora.", "Rien. Pour l'instant."),
 ("SUM_FOUND", "What Clara found out", "O que Clara descobriu", "Lo que descubrió Clara", "Ce que Clara a découvert"),
 ("SUM_LITTLE", "Almost nothing.", "Quase nada.", "Casi nada.", "Presque rien."),
 ("SUM_EXIT", "Way out:", "Saída:", "Salida:", "Sortie :"),
 ("SUM_FELL", "(fell into the alley)", "(caiu no beco)", "(cayó al callejón)", "(tombée dans la ruelle)"),
 ("SUM_LINEAGE", "Bloodline awakened (provisional):", "Linhagem que despertou (provisório):", "Linaje despertado (provisional):", "Lignée éveillée (provisoire) :"),
 ("SUM_NONE", "none, yet", "nenhuma, ainda", "ninguno, todavía", "aucune, pour l'instant"),
 ("SUM_TIME", "Time left", "Tempo restante", "Tiempo restante", "Temps restant"),
 ("SUM_NOTE", "Prototype: characters are still placeholders.", "Protótipo: personagens ainda provisórios.", "Prototipo: los personajes aún son provisionales.", "Prototype : les personnages sont encore provisoires."),
 ("STAT_HUM", "Humanity", "Humanidade", "Humanidad", "Humanité"),
 ("STAT_MIND", "Mind", "Mente", "Mente", "Esprit"),
 ("STAT_HUNGER", "Hunger", "Fome", "Hambre", "Faim"),
 ("AGAIN", "Play again", "Jogar de novo", "Jugar de nuevo", "Rejouer"),
 ("BACK", "Back", "Voltar", "Volver", "Retour"),
 ("A_EXAM", "Examine the body", "Examinar o corpo", "Examinar el cuerpo", "Examiner le corps"),
 ("A_DRINK", "Drink what's left", "Beber o que resta", "Beber lo que queda", "Boire ce qui reste"),
 ("A_HIDE", "Hide the body in the tub", "Esconder o corpo na banheira", "Esconder el cuerpo en la bañera", "Cacher le corps dans la baignoire"),
 ("T_SHEET", "Bloody sheet", "Lençol ensanguentado", "Sábana ensangrentada", "Drap ensanglanté"),
 ("A_SHEET", "Strip the sheet and take it", "Arrancar o lençol e levar", "Arrancar la sábana y llevármela", "Arracher le drap et l'emporter"),
 ("T_BAG", "Dropped purse", "Bolsa caída", "Bolso caído", "Sac tombé"),
 ("A_BAG", "Take the purse", "Pegar a bolsa", "Coger el bolso", "Prendre le sac"),
 ("T_MIRROR", "Bathroom mirror", "Espelho do banheiro", "Espejo del baño", "Miroir de la salle de bain"),
 ("A_MIRROR", "Look in the mirror", "Olhar no espelho", "Mirarme al espejo", "Me regarder dans le miroir"),
 ("A_PULSE", "Check my own pulse", "Procurar o próprio pulso", "Buscar mi propio pulso", "Chercher mon propre pouls"),
 ("T_GLASS", "Lipstick-stained glass", "Taça com batom", "Copa con carmín", "Verre taché de rouge"),
 ("A_GLASS", "Take the glass with my lipstick", "Levar a taça com o meu batom", "Llevarme la copa con mi carmín", "Emporter le verre avec mon rouge à lèvres"),
 ("T_INV", "Invitation", "Convite", "Invitación", "Invitation"),
 ("A_INV", "Read the invitation", "Ler o convite", "Leer la invitación", "Lire l'invitation"),
 ("T_PAINT", "Portrait of a woman in the rain", "Retrato de mulher na chuva", "Retrato de mujer bajo la lluvia", "Portrait d'une femme sous la pluie"),
 ("A_PAINT", "Examine the painting", "Examinar o quadro", "Examinar el cuadro", "Examiner le tableau"),
 ("T_COLL", "Art collection", "Coleção de quadros", "Colección de cuadros", "Collection de tableaux"),
 ("A_COLL", "Look at the collection", "Olhar a coleção", "Mirar la colección", "Regarder la collection"),
 ("T_SPEAKER", "Speaker", "Caixa de som", "Altavoz", "Enceinte"),
 ("A_SPEAKER", "Turn off the music", "Desligar a música", "Apagar la música", "Couper la musique"),
 ("T_PC", "Security camera computer", "Computador das câmeras", "Ordenador de las cámaras", "Ordinateur des caméras"),
 ("A_REC", "Watch the recordings", "Ver as gravações", "Ver las grabaciones", "Regarder les enregistrements"),
 ("A_ERASE", "Delete the recordings", "Apagar as gravações", "Borrar las grabaciones", "Effacer les enregistrements"),
 ("T_NOTE", "Julian's notebook", "Caderno de Julian", "Cuaderno de Julian", "Carnet de Julian"),
 ("A_NOTE", "Read the notebook", "Ler o caderno", "Leer el cuaderno", "Lire le carnet"),
 ("T_ELEV", "Elevator", "Elevador", "Ascensor", "Ascenseur"),
 ("A_ELEV", "Take the elevator down", "Descer pelo elevador", "Bajar en el ascensor", "Descendre par l'ascenseur"),
 ("T_STAIRS", "Service stairs", "Escada de serviço", "Escalera de servicio", "Escalier de service"),
 ("A_STAIRS", "Go down the service stairs", "Descer pela escada de serviço", "Bajar por la escalera de servicio", "Descendre par l'escalier de service"),
 ("T_RAIL", "Balcony railing", "Parapeito da sacada", "Barandilla del balcón", "Garde-corps du balcon"),
 ("A_RAIL", "Jump to the fire escape next door", "Pular para a escada de incêndio vizinha", "Saltar a la escalera de incendios de al lado", "Sauter sur l'escalier de secours voisin"),
]

SKIP = {"ROUTE_ELEV"}  # "elevador" também é chave interna no código; trocado à mão
LANGS = ["en", "pt_BR", "es", "fr"]


def gerar_csv():
    p = os.path.join(RAIZ, "data", "i18n", "textos.csv")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, quoting=csv.QUOTE_MINIMAL)
        w.writerow(["keys"] + LANGS)
        for k, en, pt, es, fr in T:
            w.writerow([k, en, pt, es, fr])
    print("CSV:", p, len(T), "chaves")


def aplicar():
    """Troca cada texto em PT do código por tr("CHAVE") (migração única)."""
    nao_achados = []
    for arq in ["scripts/cena01.gd", "scripts/ui.gd"]:
        p = os.path.join(RAIZ, arq)
        s = open(p, encoding="utf-8").read()
        for k, en, pt, es, fr in sorted(T, key=lambda r: -len(r[2])):
            if k in SKIP:
                continue
            lit = '"' + pt.replace('"', '\\"') + '"'
            if lit in s:
                s = s.replace(lit, 'tr("%s")' % k)
        open(p, "w", encoding="utf-8").write(s)
    for k, en, pt, es, fr in T:
        lit = '"' + pt.replace('"', '\\"') + '"'
        ok = any('tr("%s")' % k in open(os.path.join(RAIZ, a), encoding="utf-8").read() for a in ["scripts/cena01.gd", "scripts/ui.gd"])
        if not ok:
            nao_achados.append(k)
    print("chaves sem uso no código:", nao_achados)


if __name__ == "__main__":
    if "--aplicar" in sys.argv:
        aplicar()
    gerar_csv()
