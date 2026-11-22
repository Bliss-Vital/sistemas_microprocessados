# =====================================================================
# configurar_telegram.ps1 - completa D:\iot\segredos\telegram.json:
#   1. confere o token (getMe) e mostra o nome do bot
#   2. descobre o chat_id a partir da ultima mensagem mandada ao bot
#      (getUpdates) e grava no arquivo
#   3. manda uma mensagem de teste
# O token NUNCA e mostrado na tela.
# Antes: criar telegram.json com { "token": "...", "chat_id": 0 } e mandar
# qualquer mensagem ao bot no Telegram.
# Uso:  .\configurar_telegram.ps1            (descobre o chat_id e testa)
#       .\configurar_telegram.ps1 -SoTeste   (so manda a mensagem de teste)
# =====================================================================
param([switch]$SoTeste)
$ErrorActionPreference = "Stop"
$arq = "D:\iot\segredos\telegram.json"
if (-not (Test-Path $arq)) { Write-Host "Falta $arq (passo 4)."; exit 1 }

try { $cfg = Get-Content $arq -Raw | ConvertFrom-Json }
catch { Write-Host "telegram.json nao e um JSON valido. Confira as aspas e as chaves { }."; exit 1 }
$token = "$($cfg.token)".Trim()
if ($token -notmatch '^\d+:[A-Za-z0-9_-]{30,}$') {
  Write-Host "O token nao tem o formato esperado (numeros:letras). Confira se colou inteiro, entre aspas."
  exit 1
}
$api = "https://api.telegram.org/bot$token"

function Chama($metodo, $corpo) {
  try {
    if ($corpo) { return Invoke-RestMethod -Method Post -Uri "$api/$metodo" -ContentType "application/json; charset=utf-8" -Body ([Text.Encoding]::UTF8.GetBytes(($corpo | ConvertTo-Json -Compress))) }
    return Invoke-RestMethod -Uri "$api/$metodo"
  } catch {
    $codigo = $_.Exception.Response.StatusCode.value__
    if ($codigo -eq 401) { Write-Host "O Telegram recusou o token (401). Copie de novo do BotFather." }
    else { Write-Host "Erro ao chamar o Telegram ($metodo): codigo $codigo" }
    exit 1
  }
}

# 1. token valido?
$eu = Chama "getMe"
Write-Host "Token OK: bot @$($eu.result.username) ($($eu.result.first_name))"

# 2. chat_id
if (-not $SoTeste) {
  $up = Chama "getUpdates"
  $msgs = @($up.result | Where-Object { $_.message -and $_.message.chat.type -eq "private" })
  if ($msgs.Count -eq 0) {
    Write-Host "Nenhuma mensagem encontrada. No Telegram, mande 'oi' para @$($eu.result.username) e rode de novo."
    exit 1
  }
  $ult = $msgs[-1].message
  $cfg.chat_id = [long]$ult.chat.id
  [IO.File]::WriteAllText($arq, ($cfg | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding($false)))
  Write-Host "chat_id encontrado e gravado: conversa com $($ult.chat.first_name) (mensagem: '$($ult.text)')"
}

if (-not $cfg.chat_id -or [long]$cfg.chat_id -eq 0) { Write-Host "chat_id ainda e 0."; exit 1 }

# 3. teste
# (emoji montado pelo codigo: o PowerShell 5.1 le .ps1 sem BOM como ANSI)
$txt = [char]::ConvertFromUtf32(0x2705) + " Bot do alarme IoT configurado. Os avisos de impacto vao chegar aqui. " + (Get-Date -Format "dd/MM/yyyy HH:mm:ss")
$r = Chama "sendMessage" @{ chat_id = [long]$cfg.chat_id; text = $txt }
if ($r.ok) { Write-Host "Mensagem de teste enviada. Confira no Telegram." }
