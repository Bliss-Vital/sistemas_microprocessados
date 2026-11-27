# =====================================================================
# gerar_config.ps1 - gera firmware\alarme_iot\config.h a partir do
# perfil ativo (D:\iot\segredos\perfil-ativo.txt) e do Wi-Fi em
# D:\iot\segredos\wifi.json. O config.h fica FORA do git.
# Uso:
#   .\gerar_config.ps1             placa real, perfil ativo (local/turma)
#   .\gerar_config.ps1 -Perfil X   outro perfil
#   .\gerar_config.ps1 -Wokwi      simulacao: broker PUBLICO, sem TLS e
#                                  sem nenhuma senha nossa
#   .\gerar_config.ps1 -Publico    PLANO B da placa real: o Wi-Fi do
#                                  wifi.json + broker PUBLICO sem TLS (se
#                                  o firewall do notebook barrar a placa)
#   .\gerar_config.ps1 -Lab        SERVIDOR DO LABORATORIO (roteiro 6 do
#                                  professor): porta 1883 sem TLS, usuario
#                                  esp32 com a senha de servidor-lab.json.
#                                  IP do notebook: -Servidor X.X.X.X, ou o
#                                  host_esp32 do perfil ativo.
# wifi.json (criar uma vez, 2,4 GHz):
#   { "ssid": "NOME_DA_REDE", "senha": "SENHA_DA_REDE" }
# servidor-lab.json: { "pagina": "...", "esp32": "...", "painel": "..." }
# =====================================================================
param([string]$Perfil, [switch]$Wokwi, [switch]$Publico, [switch]$Lab, [string]$Servidor)
$ErrorActionPreference = "Stop"
$seg  = "D:\iot\segredos"
$dest = Join-Path $PSScriptRoot "..\firmware\alarme_iot\config.h"

function C([string]$s) { '"' + ($s -replace '\\', '\\' -replace '"', '\"') + '"' }   # literal C

# wifi.json: uma rede { "ssid": "...", "senha": "..." } ou uma LISTA delas
# [ {...}, {...} ]. LerWifi devolve a primeira (modos antigos);
# LerRedesWifi devolve todas (modo -Lab, WiFiMulti).
function LerRedesWifi {
  $wf = Join-Path $seg "wifi.json"
  if (Test-Path $wf) {
    $j = Get-Content $wf -Raw | ConvertFrom-Json
    $redes = @($j | ForEach-Object { $_ } | Where-Object { $_.ssid })
    if ($redes.Count -gt 0) { return ,$redes }
  }
  Write-Host "AVISO: $wf nao existe ou esta vazio; o config.h sai com Wi-Fi de exemplo (compila, mas nao conecta)."
  return ,@([pscustomobject]@{ ssid = "NOME_DA_REDE"; senha = "SENHA_DA_REDE" })
}
function LerWifi { return (LerRedesWifi)[0] }

if ($Wokwi -or $Publico) {
  # Prefixo aleatorio fixo: no broker publico qualquer um ve os topicos,
  # entao eles precisam ser unicos (e nunca levar dados ou senhas reais).
  $arqPref = Join-Path $seg "wokwi-prefixo.txt"
  if (-not (Test-Path $arqPref)) {
    $novo = "ufabc-" + ([guid]::NewGuid().ToString("N").Substring(0, 8))
    [IO.File]::WriteAllText($arqPref, $novo, (New-Object Text.UTF8Encoding($false)))
  }
  $pre = (Get-Content $arqPref -Raw).Trim()
  $eq = "eq01"
  $cfg = @{
    modo = 1; canal = 6; ssid = "Wokwi-GUEST"; senhaWifi = ""; host = "broker.hivemq.com"; porta = 1883
    usuario = ""; senha = ""; equipe = $eq
    dados = "$pre/sensor/$eq/accel/xyz"; alarme = "$pre/sensor/$eq/alarme"
    status = "$pre/sensor/$eq/status"; ack = "$pre/sensor/$eq/threshold/ack"
    limiar = "$pre/config/$eq/threshold"; ca = ""; origem = "Wokwi (broker publico)"
  }
  if ($Publico) {     # placa real numa rede de verdade, sem TLS: plano B
    $w = LerWifi
    $cfg.canal = 0; $cfg.ssid = $w.ssid; $cfg.senhaWifi = $w.senha
    $cfg.origem = "PLANO B: Wi-Fi real + broker publico sem TLS"
  }
} elseif ($Lab) {
  # Servidor do lab: Mosquitto 2.0.22 no notebook, 1883 sem TLS, com senha.
  $arqLab = Join-Path $seg "servidor-lab.json"
  if (-not (Test-Path $arqLab)) { throw "Falta $arqLab (Etapa 2A, passo 3)." }
  $sl = Get-Content $arqLab -Raw | ConvertFrom-Json
  if (-not $sl.esp32) { throw "$arqLab nao tem a senha do usuario 'esp32'." }
  if (-not $Servidor) {
    $pa = (Get-Content "$seg\perfil-ativo.txt" -Raw).Trim()
    $Servidor = (Get-Content "$seg\perfis\$pa\perfil.json" -Raw | ConvertFrom-Json).host_esp32
  }
  $redes = LerRedesWifi
  $w = $redes[0]
  $eq = "eq01"
  $cfg = @{
    modo = 0; lab = 1; canal = 0; ssid = $w.ssid; senhaWifi = $w.senha; host = $Servidor; porta = 1883
    redes = $redes; mdns = $env:COMPUTERNAME.ToLower()
    usuario = "esp32"; senha = $sl.esp32; equipe = $eq
    dados = "sensor/$eq/accel/xyz"; alarme = "sensor/$eq/alarme"; status = "sensor/$eq/status"
    ack = "sensor/$eq/threshold/ack"; limiar = "config/$eq/threshold"
    ca = ""; origem = "servidor do laboratorio (1883, sem TLS)"
  }
} else {
  if (-not $Perfil) { $Perfil = (Get-Content "$seg\perfil-ativo.txt" -Raw).Trim() }
  $p = Get-Content "$seg\perfis\$Perfil\perfil.json" -Raw | ConvertFrom-Json
  $w = LerWifi
  if (-not $p.tls) { throw "O firmware da placa real usa TLS; o perfil '$Perfil' esta sem TLS." }
  $cfg = @{
    modo = 0; canal = 0; ssid = $w.ssid; senhaWifi = $w.senha; host = $p.host_esp32; porta = $p.porta
    usuario = $p.usuarios.esp32.usuario; senha = $p.usuarios.esp32.senha; equipe = $p.equipe
    dados = $p.topicos.dados; alarme = $p.topicos.alarme; status = $p.topicos.status
    ack = $p.topicos.ack; limiar = $p.topicos.threshold
    ca = (Get-Content $p.ca -Raw).Trim(); origem = "perfil '$Perfil'"
  }
}

$ca = if ($cfg.ca) { $cfg.ca } else { "(nao usado: modo sem TLS)" }
$modoLab = if ($cfg.lab) { 1 } else { 0 }
# So no -Lab: lista de redes (WiFiMulti) e nome mDNS do notebook
$extraLab = ""
if ($cfg.lab) {
  $itens = ($cfg.redes | ForEach-Object { "{ $(C $_.ssid), $(C $_.senha) }" }) -join ", "
  $extraLab = "#define WIFI_REDES { $itens }`n#define MQTT_MDNS  $(C $cfg.mdns)`n"
}
$txt = @"
// =====================================================================
// config.h - GERADO por broker_local\gerar_config.ps1 ($($cfg.origem))
// em $(Get-Date -Format 'dd/MM/yyyy HH:mm'). NAO versionar (contem senhas).
// =====================================================================
#pragma once
#define MODO_WOKWI $($cfg.modo)
#define MODO_LAB   $modoLab

#define WIFI_CANAL  $($cfg.canal)
#define WIFI_SSID   $(C $cfg.ssid)
#define WIFI_SENHA  $(C $cfg.senhaWifi)

#define MQTT_SERVIDOR $(C $cfg.host)
#define MQTT_PORTA    $($cfg.porta)
#define MQTT_USUARIO  $(C $cfg.usuario)
#define MQTT_SENHA    $(C $cfg.senha)
$extraLab
#define EQUIPE           $(C $cfg.equipe)
#define TOPICO_DADOS     $(C $cfg.dados)
#define TOPICO_ALARME    $(C $cfg.alarme)
#define TOPICO_STATUS    $(C $cfg.status)
#define TOPICO_ACK       $(C $cfg.ack)
#define TOPICO_LIMIAR    $(C $cfg.limiar)

static const char CA_CERT[] = R"EOF(
$ca
)EOF";
"@
[IO.File]::WriteAllText((Resolve-Path (Split-Path $dest)).Path + "\config.h", ($txt -replace "`r`n", "`n"),
                        (New-Object Text.UTF8Encoding($false)))
Write-Host "config.h gerado ($($cfg.origem)): broker $($cfg.host):$($cfg.porta), topico de dados $($cfg.dados)"
if ($cfg.lab) { Write-Host "Modo LAB: $($cfg.redes.Count) rede(s) Wi-Fi; mDNS '$($cfg.mdns).local'; IP de reserva $($cfg.host). Na placa, 'broker <ip>' troca sem regravar." }
if ($Wokwi -or $Publico) { Write-Host "No MQTT Explorer, assine: $($cfg.dados -replace '/sensor/.*$', '')/#  em broker.hivemq.com:1883" }
