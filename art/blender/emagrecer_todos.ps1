# Emagrece todos os modelos da Meshy para o jogo (veja art/blender/emagrecer.py).
# Uso, na pasta do projeto:  powershell -File art\blender\emagrecer_todos.ps1 [pasta_de_fotos]
# Saída: assets/props/<categoria>/<Nome>.glb
param([string]$Fotos = "")
$blender = "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
$raiz = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

# nome = pasta de origem, categoria de saída, maior medida real (m), triângulos, textura (px)
$lista = @(
    @("09_cenario\objetos\Timeless_Tomes", "objetos", 0.5, 2000, 512),
    @("09_cenario\objetos\model", "objetos", 0.5, 3000, 512),
    @("09_cenario\rua\Rusty_drain_grate", "rua", 0.6, 2000, 512),
    @("09_cenario\objetos\Vintage_Brass_Key", "objetos", 0.08, 3000, 512),
    @("09_cenario\rua\Rusty_Electrical_Panel", "rua", 1.5, 6000, 1024),
    @("09_cenario\objetos\Knight_Sword", "objetos", 1.1, 4000, 1024),
    @("09_cenario\rua\Rusty_Sewer_Pump_Control_Panel", "rua", 1.7, 8000, 1024),
    @("02_personagens\Hollow_Gaze", "personagens", 0.45, 10000, 1024),
    @("02_personagens\Headless_Mannequin", "personagens", 1.45, 8000, 1024),
    @("09_cenario\rua\Street_Lamp", "rua", 4.5, 6000, 1024),
    @("09_cenario\rua\Road_Intersection", "rua", 12.0, 4000, 1024),
    @("09_cenario\rua\Concrete_Barrier", "rua", 2.3, 3000, 1024),
    @("02_personagens\Intense_Close_Up_Portrait", "personagens", 0.5, 10000, 1024),
    @("09_cenario\rua\Utility_Pole", "rua", 9.0, 6000, 1024),
    @("09_cenario\rua\Sidewalk", "rua", 3.0, 3000, 1024),
    @("09_cenario\objetos\IV_Drip_Setup", "objetos", 1.8, 6000, 1024),
    @("09_cenario\rua\Rusted_Fuel_Drum", "rua", 0.9, 4000, 1024),
    @("09_cenario\rua\Park_Bench", "rua", 1.8, 6000, 1024),
    @("09_cenario\rua\Urban_Office_Buildings", "rua", 40.0, 15000, 1024),
    @("09_cenario\rua\Barbed_Wire_Fence", "rua", 3.0, 8000, 1024),
    @("09_cenario\pedra_e_estatuas\Classical_Standing_Angel_No_Base", "pedra_e_estatuas", 1.8, 15000, 1024),
    @("09_cenario\rua\Weathered_Wooden_Dock", "rua", 6.0, 8000, 1024),
    @("09_cenario\rua\Cracked_Urban_Roadway", "rua", 8.0, 4000, 1024),
    @("09_cenario\pedra_e_estatuas\Basalt_Wall_Slab_Double_Width", "pedra_e_estatuas", 3.0, 4000, 1024),
    @("09_cenario\pedra_e_estatuas\Winged_Angel_Relief", "pedra_e_estatuas", 2.0, 15000, 1024),
    @("09_cenario\objetos\Vintage_Toolbox", "objetos", 1.0, 8000, 1024),
    @("09_cenario\rua\Cracked_Asphalt_Street_Tile", "rua", 4.0, 4000, 1024),
    @("09_cenario\rua\Cracked_Crosswalk_Tile", "rua", 4.0, 4000, 1024),
    @("09_cenario\objetos\Toilet_Paper_Roll", "objetos", 0.12, 2000, 512),
    @("09_cenario\pedra_e_estatuas\White_Marble_Texture", "pedra_e_estatuas", 2.0, 4000, 1024),
    @("09_cenario\objetos\Garage_Storage_Wall_Rack", "objetos", 2.0, 15000, 1024),
    @("09_cenario\objetos\Folded_Burlap_Cloth", "objetos", 0.6, 4000, 1024),
    @("09_cenario\objetos\Grand_Oak_Hotel_Housekeeping_Cart", "objetos", 1.5, 15000, 1024)
)

foreach ($m in $lista) {
    $pasta = Join-Path $raiz $m[0]
    $nome = Split-Path -Leaf $m[0]
    $arq = Get-ChildItem $pasta -Include *.fbx, *.glb -Recurse | Select-Object -First 1
    if (-not $arq) { "SEM MODELO: $nome"; continue }
    $saida = Join-Path $raiz ("assets\props\{0}\{1}.glb" -f $m[1], $nome)
    $args = @("-b", "-P", (Join-Path $PSScriptRoot "emagrecer.py"), "--", $arq.FullName, $saida, $m[2], $m[3], $m[4])
    if ($Fotos) { $args += (Join-Path $Fotos "$nome.png") }
    $r = & $blender @args 2>&1 | Select-String "RESULTADO|Error"
    if ($r) { $r | ForEach-Object { $_.Line } } else { "FALHOU: $nome" }
}
"FIM"
