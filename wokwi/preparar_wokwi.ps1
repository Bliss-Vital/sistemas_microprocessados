# =====================================================================
# preparar_wokwi.ps1 - junta em wokwi\projeto\ os arquivos para colar
# no Wokwi (wokwi.com, projeto ESP32 novo):
#   sketch.ino      (= firmware\alarme_iot\alarme_iot.ino)
#   config.h        (versao WOKWI: broker publico, SEM nenhuma senha)
#   deteccao.h, mpu6050.h, diagram.json, libraries.txt
# A pasta wokwi\projeto\ fica fora do git (e copia gerada).
# =====================================================================
$ErrorActionPreference = "Stop"
$raiz = Resolve-Path (Join-Path $PSScriptRoot "..")
$fw   = Join-Path $raiz "firmware\alarme_iot"
$out  = Join-Path $PSScriptRoot "projeto"

& (Join-Path $raiz "broker_local\gerar_config.ps1") -Wokwi
$cfg = Get-Content (Join-Path $fw "config.h") -Raw
if ($cfg -notmatch '#define MODO_WOKWI 1') { throw "config.h nao esta no modo Wokwi; nada foi copiado." }

New-Item -ItemType Directory -Force $out | Out-Null
Copy-Item (Join-Path $fw "alarme_iot.ino") (Join-Path $out "sketch.ino") -Force
foreach ($f in "config.h", "deteccao.h", "mpu6050.h") { Copy-Item (Join-Path $fw $f) $out -Force }
Copy-Item (Join-Path $PSScriptRoot "diagram.json") $out -Force
[IO.File]::WriteAllText((Join-Path $out "libraries.txt"), "PubSubClient`n", (New-Object Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "Pronto: $out"
Get-ChildItem $out | ForEach-Object { Write-Host "  $($_.Name)" }
Write-Host ""
Write-Host "ATENCAO: o config.h do firmware agora esta no modo Wokwi."
Write-Host "Para voltar a placa real: broker_local\gerar_config.ps1"
