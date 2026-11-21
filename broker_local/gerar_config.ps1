# =====================================================================
# gerar_config.ps1 - gera firmware\alarme_iot\config.h a partir do
# perfil ativo (D:\iot\segredos\perfil-ativo.txt) e do Wi-Fi em
# D:\iot\segredos\wifi.json. O config.h fica FORA do git.
# Uso:
#   .\gerar_config.ps1             placa real, perfil ativo (local/turma)
#   .\gerar_config.ps1 -Perfil X   outro perfil
#   .\gerar_config.ps1 -Wokwi      simulacao: broker PUBLICO, sem TLS e
#                                  sem nenhuma senha nossa
# wifi.json (criar uma vez, 2,4 GHz):
#   { "ssid": "NOME_DA_REDE", "senha": "SENHA_DA_REDE" }
# =====================================================================
param([string]$Perfil, [switch]$Wokwi)
$ErrorActionPreference = "Stop"
$seg  = "D:\iot\segredos"
$dest = Join-Path $PSScriptRoot "..\firmware\alarme_iot\config.h"

function C([string]$s) { '"' + ($s -replace '\\', '\\' -replace '"', '\"') + '"' }   # literal C

if ($Wokwi) {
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
    modo = 1; ssid = "Wokwi-GUEST"; senhaWifi = ""; host = "broker.hivemq.com"; porta = 1883
    usuario = ""; senha = ""; equipe = $eq
    dados = "$pre/sensor/$eq/accel/xyz"; alarme = "$pre/sensor/$eq/alarme"
    status = "$pre/sensor/$eq/status"; ack = "$pre/sensor/$eq/threshold/ack"
    limiar = "$pre/config/$eq/threshold"; ca = ""; origem = "Wokwi (broker publico)"
  }
} else {
  if (-not $Perfil) { $Perfil = (Get-Content "$seg\perfil-ativo.txt" -Raw).Trim() }
  $p = Get-Content "$seg\perfis\$Perfil\perfil.json" -Raw | ConvertFrom-Json
  $wf = Join-Path $seg "wifi.json"
  if (Test-Path $wf) { $w = Get-Content $wf -Raw | ConvertFrom-Json }
  else {
    Write-Host "AVISO: $wf nao existe; o config.h sai com Wi-Fi de exemplo (compila, mas nao conecta)."
    $w = [pscustomobject]@{ ssid = "NOME_DA_REDE"; senha = "SENHA_DA_REDE" }
  }
  if (-not $p.tls) { throw "O firmware da placa real usa TLS; o perfil '$Perfil' esta sem TLS." }
  $cfg = @{
    modo = 0; ssid = $w.ssid; senhaWifi = $w.senha; host = $p.host_esp32; porta = $p.porta
    usuario = $p.usuarios.esp32.usuario; senha = $p.usuarios.esp32.senha; equipe = $p.equipe
    dados = $p.topicos.dados; alarme = $p.topicos.alarme; status = $p.topicos.status
    ack = $p.topicos.ack; limiar = $p.topicos.threshold
    ca = (Get-Content $p.ca -Raw).Trim(); origem = "perfil '$Perfil'"
  }
}

$ca = if ($cfg.ca) { $cfg.ca } else { "(nao usado no modo Wokwi)" }
$txt = @"
// =====================================================================
// config.h - GERADO por broker_local\gerar_config.ps1 ($($cfg.origem))
// em $(Get-Date -Format 'dd/MM/yyyy HH:mm'). NAO versionar (contem senhas).
// =====================================================================
#pragma once
#define MODO_WOKWI $($cfg.modo)

#define WIFI_SSID   $(C $cfg.ssid)
#define WIFI_SENHA  $(C $cfg.senhaWifi)

#define MQTT_SERVIDOR $(C $cfg.host)
#define MQTT_PORTA    $($cfg.porta)
#define MQTT_USUARIO  $(C $cfg.usuario)
#define MQTT_SENHA    $(C $cfg.senha)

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
if ($Wokwi) { Write-Host "No MQTT Explorer, assine: $($cfg.dados -replace '/sensor/.*$', '')/#  em broker.hivemq.com:1883" }
