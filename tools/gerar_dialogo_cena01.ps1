# Gera data/dialogos/cena01.dialogue (Dialogue Manager 3) a partir das chaves de data/i18n/textos.csv.
# Cada fala leva [ID:CHAVE]: no jogo o Dialogue Manager mostra tr(CHAVE), então as traduções
# continuam vindo da tabela. O texto em inglês no arquivo serve só para ler e editar.
# Uso, na pasta do projeto:  powershell -File tools\gerar_dialogo_cena01.ps1
# Depois de editar à mão o .dialogue, NÃO rode de novo (ele seria sobrescrito).
$raiz = Split-Path -Parent $PSScriptRoot
$txt = @{}
Import-Csv (Join-Path $raiz "data\i18n\textos.csv") -Encoding UTF8 | ForEach-Object { $txt[$_.keys] = $_.en }

function L([string]$chave, [string]$recuo = "") {
    if (-not $txt.ContainsKey($chave)) { throw "chave inexistente: $chave" }
    # ": " faria o Dialogue Manager achar que é o nome de quem fala
    $t = $txt[$chave].Replace(": ", "\: ").Replace("`n", " ")
    return "$recuo$t [ID:$chave]"
}

# título -> lista de chaves (sequências simples)
$simples = [ordered]@{
    "abertura" = "INTRO_1", "INTRO_2", "INTRO_3", "INTRO_4", "INTRO_5"
    "inicio" = "START_1", "START_2"
    "sirenes" = @("SIRENS")
    "porta_trancada" = @("DOOR_LOCKED_SAY")
    "zona_sala" = @("ZONE_SALA")
    "zona_escritorio" = @("ZONE_ESCRITORIO")
    "zona_hall" = @("ZONE_HALL")
    "zona_corredor" = @("ZONE_CORREDOR")
    "zona_sacada" = "ZONE_SACADA_1", "ZONE_SACADA_2"
    "examinar" = "EXAM_1", "EXAM_2", "EXAM_3"
    "beber" = "DRINK_1", "DRINK_2", "DRINK_3"
    "esconder" = "HIDE_1", "HIDE_2"
    "lencol" = "SHEET_1", "SHEET_2"
    "bolsa" = "BAG_1", "BAG_2", "BAG_3"
    "espelho" = "MIRROR_1", "MIRROR_2", "MIRROR_3"
    "pulso" = "PULSE_1", "PULSE_2", "PULSE_3"
    "convite" = "INV_1", "INV_2"
    "quadro" = "PAINT_1", "PAINT_2", "PAINT_3"
    "colecao" = "COLL_1", "COLL_2"
    "musica" = "MUSIC_1", "MUSIC_2"
    "gravacao" = "REC_1", "REC_2", "REC_3"
    "apagar" = "ERASE_1", "ERASE_2"
    "caderno" = "NOTE_1", "NOTE_2", "NOTE_3"
    "crise_porteiro" = "CR_DOOR_1", "CR_DOOR_2"
    "crise_policial" = "CR_COP_1", "CR_COP_2"
    "crise_porta" = "CR_CAUGHT_1", "CR_CAUGHT_2"
    "congelou" = "FREEZE_1", "FREEZE_2"
    "r_andros" = "R_ANDROS_1", "R_ANDROS_2"
    "r_saparava" = "R_SAPARAVA_1", "R_SAPARAVA_2"
    "r_arcani" = "R_ARCANI_1", "R_ARCANI_2"
    "r_etemmu" = "R_ETEMMU_1", "R_ETEMMU_2"
    "pulo" = "JUMP_1", "JUMP_2"
    "pulo_ok" = @("JUMP_OK")
    "pulo_caiu" = "JUMP_FAIL_1", "JUMP_FAIL_2"
}

$o = New-Object System.Collections.Generic.List[string]
$o.Add("# Cena 1, ""Despertar"". Falas e narracao da Clara.")
$o.Add("# [ID:CHAVE] = chave em data/i18n/textos.csv (as traducoes vem de la).")
$o.Add("# tem(""x"") = a Clara ja fez a acao x; pistas() = quantas pistas a policia vai achar.")
$o.Add("")
foreach ($t in $simples.Keys) {
    $o.Add("~ $t")
    foreach ($c in $simples[$t]) { $o.Add((L $c)) }
    $o.Add("=> END")
    $o.Add("")
}
# falas que dependem do que a jogadora fez
$o.Add("~ taca"); $o.Add((L "GLASS_1"))
$o.Add("if tem(""bolsa"")"); $o.Add((L "GLASS_BAG" "`t")); $o.Add("else"); $o.Add((L "GLASS_NOBAG" "`t"))
$o.Add("=> END"); $o.Add("")
$o.Add("~ r_janos")
$o.Add("if tem(""bolsa"")"); $o.Add((L "R_JANOS_BAG" "`t")); $o.Add("else"); $o.Add((L "R_JANOS" "`t"))
$o.Add((L "R_JANOS_2")); $o.Add("=> END"); $o.Add("")
$o.Add("~ final"); $o.Add((L "END_1"))
$o.Add("if pistas() <= 1"); $o.Add((L "END_CLEAN" "`t"))
$o.Add("elif pistas() <= 3"); $o.Add((L "END_SOME" "`t"))
$o.Add("else"); $o.Add((L "END_MANY" "`t"))
$o.Add("if tem(""quadro"")"); $o.Add((L "END_ELODIE" "`t")); $o.Add("else"); $o.Add((L "END_NOTHING" "`t"))
$o.Add("=> END")

$dst = Join-Path $raiz "data\dialogos\cena01.dialogue"
New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
[IO.File]::WriteAllLines($dst, $o, (New-Object Text.UTF8Encoding $false))
"ok: $dst ($($o.Count) linhas)"
