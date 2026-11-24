# =====================================================================
# criar_perfil_wokwi.ps1 - cria D:\iot\segredos\perfis\wokwi\ para o
# Node-RED acompanhar a placa simulada do Wokwi pelo broker PUBLICO
# (broker.hivemq.com, TLS 8883). Nao ha segredo: usuario e senha sao
# ficticios, porque o broker publico aceita qualquer um.
#   perfil.json  topicos com o MESMO prefixo do config.h do Wokwi
#                (D:\iot\segredos\wokwi-prefixo.txt, criado se faltar)
#   ca.crt       autoridades que assinam o certificado do HiveMQ, tiradas
#                da lista do Node.js
# O perfil ativo NAO muda. Uso:
#   .\criar_perfil_wokwi.ps1
#   ..\nodered\iniciar_node_red.ps1 -Perfil wokwi
# =====================================================================
param([string]$Perfil = "wokwi", [string]$Equipe = "eq01")
$ErrorActionPreference = "Stop"
$seg  = "D:\iot\segredos"
$dir  = Join-Path $seg "perfis\$Perfil"
$utf8 = New-Object Text.UTF8Encoding($false)
New-Item -ItemType Directory -Force $dir | Out-Null

# prefixo unico (o mesmo que o gerar_config.ps1 -Wokwi usa)
$arqPref = Join-Path $seg "wokwi-prefixo.txt"
if (-not (Test-Path $arqPref)) {
  [IO.File]::WriteAllText($arqPref, "ufabc-" + [guid]::NewGuid().ToString("N").Substring(0, 8), $utf8)
}
$pre = (Get-Content $arqPref -Raw).Trim()

# ca.crt: raizes da Amazon (emissora do certificado do HiveMQ)
$ca = (Join-Path $dir "ca.crt") -replace '\\', '/'
$env:CA_DESTINO = $ca
& node -e "const X=require('crypto').X509Certificate;const r=require('tls').rootCertificates.filter(p=>/Amazon Root|Starfield Serv/.test(new X(p).subject));require('fs').writeFileSync(process.env.CA_DESTINO,r.join('\n')+'\n');console.log(r.length+' certificados em '+process.env.CA_DESTINO)"
$codigo = $LASTEXITCODE
Remove-Item Env:CA_DESTINO
if ($codigo -ne 0) { throw "o Node.js nao gerou o ca.crt" }

$pub = [ordered]@{ usuario = "publico"; senha = "publico" }
$p = [ordered]@{
  perfil     = $Perfil
  descricao  = "Broker PUBLICO do HiveMQ (TLS) para o painel ver o Wokwi. Sem segredos."
  host       = "broker.hivemq.com"
  host_esp32 = "broker.hivemq.com"
  porta      = 8883
  tls        = $true
  ca         = $ca
  equipe     = $Equipe
  topicos    = [ordered]@{
    dados     = "$pre/sensor/$Equipe/accel/xyz"
    alarme    = "$pre/sensor/$Equipe/alarme"
    status    = "$pre/sensor/$Equipe/status"
    ack       = "$pre/sensor/$Equipe/threshold/ack"
    threshold = "$pre/config/$Equipe/threshold"
    teste     = "$pre/sensor/$Equipe/teste"
  }
  usuarios   = [ordered]@{ esp32 = $pub; painel = $pub; simulador = $pub; teste = $pub }
}
[IO.File]::WriteAllText((Join-Path $dir "perfil.json"), ($p | ConvertTo-Json -Depth 5), $utf8)
Write-Host "Perfil '$Perfil' criado em $dir"
Write-Host "Prefixo dos seus topicos: $pre   (no MQTT Explorer, assine $pre/#)"
