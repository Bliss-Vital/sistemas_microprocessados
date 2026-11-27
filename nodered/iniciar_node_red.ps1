# =====================================================================
# iniciar_node_red.ps1 - inicia o Node-RED com o fluxo do projeto
# (nodered\fluxo_alarme.json) e as credenciais do PERFIL ATIVO.
# ---------------------------------------------------------------------
# Nenhuma senha fica no fluxo nem no arquivo de credenciais: os dois so
# tem referencias como ${MQTT_SENHA}, que este script preenche como
# variaveis de ambiente, lendo D:\iot\segredos (so nesta janela).
#   Editor:   http://127.0.0.1:1880
#   Painel:   http://127.0.0.1:1880/dashboard
# Uso:  .\iniciar_node_red.ps1            SERVIDOR DO LAB: 127.0.0.1:1883 sem
#                                          TLS, usuario "painel" (senha em
#                                          D:\iot\segredos\servidor-lab.json)
#       .\iniciar_node_red.ps1 -Perfil X   broker seguro TLS do perfil X
#                                          (gerar antes: montar_fluxo.py --tls)
# Antes: broker rodando (servidor do lab: mosquitto 2.0.22 com
# D:\iot\servidor-lab\mosquitto.conf) e a placa ou o simulador.
# =====================================================================
param([string]$Perfil)
$ErrorActionPreference = "Stop"
$seg   = "D:\iot\segredos"
$nr    = "D:\iot\ferramentas\node-red"
$fluxo = Join-Path $PSScriptRoot "fluxo_alarme.json"
$cred  = Join-Path $PSScriptRoot "fluxo_alarme_cred.json"   # fora do git (*_cred.json)

$usaTls = (Get-Content $fluxo -Raw) -match '"usetls":\s*true'
if (-not $Perfil) {
  # Servidor do laboratorio (roteiro 6 do professor): perfil montado aqui
  if ($usaTls) { Write-Host "AVISO: o fluxo esta na versao TLS. Rode: montar_fluxo.py (sem --tls)" }
  $sl = Get-Content "$seg\servidor-lab.json" -Raw | ConvertFrom-Json
  $Perfil = "lab"
  $p = [pscustomobject]@{
    host = "127.0.0.1"; porta = 1883; ca = ""; equipe = "eq01"
    usuarios = [pscustomobject]@{ painel = [pscustomobject]@{ usuario = "painel"; senha = $sl.painel } }
    topicos  = [pscustomobject]@{ dados = "sensor/eq01/accel/xyz"; alarme = "sensor/eq01/alarme"
                                  status = "sensor/eq01/status"; ack = "sensor/eq01/threshold/ack"
                                  threshold = "config/eq01/threshold" }
  }
} else {
  if (-not $usaTls) { Write-Host "AVISO: o fluxo esta na versao SEM TLS. Rode: montar_fluxo.py --tls" }
  $p = Get-Content "$seg\perfis\$Perfil\perfil.json" -Raw | ConvertFrom-Json
}

# ---- variaveis lidas pelo fluxo (${NOME} nos nos) --------------------
$env:MQTT_HOST     = $p.host
$env:MQTT_PORTA    = "$($p.porta)"
$env:MQTT_USUARIO  = $p.usuarios.painel.usuario
$env:MQTT_SENHA    = $p.usuarios.painel.senha
$env:MQTT_CA       = $p.ca
$env:NR_CLIENTID   = "nodered-$($p.equipe)-" + ([guid]::NewGuid().ToString("N").Substring(0, 4))
$env:TOPICO_DADOS  = $p.topicos.dados
$env:TOPICO_ALARME = $p.topicos.alarme
$env:TOPICO_STATUS = $p.topicos.status
$env:TOPICO_ACK    = $p.topicos.ack
$env:TOPICO_LIMIAR = $p.topicos.threshold
$env:PERFIL        = $Perfil

# (27/11: o Telegram saiu do projeto; nao ha mais token aqui.)

# ---- arquivo de credenciais: so referencias, nenhuma senha -----------
$refs = '{"broker_mqtt":{"user":"${MQTT_USUARIO}","password":"${MQTT_SENHA}"}}'
[IO.File]::WriteAllText($cred, $refs, (New-Object Text.UTF8Encoding($false)))

if (-not (Get-NetTCPConnection -LocalPort ([int]$p.porta) -State Listen -ErrorAction SilentlyContinue) -and $p.host -eq "127.0.0.1") {
  Write-Host "AVISO: nada escutando na porta $($p.porta). Inicie o broker: broker_local\iniciar_broker_local.ps1"
}
Write-Host "Node-RED com o perfil '$Perfil' ($($p.host):$($p.porta), usuario '$($p.usuarios.painel.usuario)')"
Write-Host "Editor: http://127.0.0.1:1880   Painel: http://127.0.0.1:1880/dashboard   (Ctrl+C para parar)"
Push-Location $nr
try { & node "node_modules\node-red\red.js" --userDir "$nr\dados" $fluxo }
finally { Pop-Location }
