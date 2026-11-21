# =====================================================================
# testar_acl.ps1 - prova a seguranca do broker do perfil ativo:
# TLS obrigatorio, login obrigatorio e ACL por papel (o permitido chega;
# o proibido e descartado em silencio). Precisa do broker rodando
# (broker_local\iniciar_broker_local.ps1 em outra janela).
# Uso:  .\testar_acl.ps1      ->  tabela PASSOU/FALHOU (sem senhas)
# =====================================================================
param([string]$Perfil)
$seg  = "D:\iot\segredos"
$mosq = "D:\iot\ferramentas\mosquitto"
if (-not $Perfil) { $Perfil = (Get-Content "$seg\perfil-ativo.txt" -Raw).Trim() }
$p = Get-Content "$seg\perfis\$Perfil\perfil.json" -Raw | ConvertFrom-Json
$base = @("-h", $p.host, "-p", "$($p.porta)", "--cafile", $p.ca)

function Cred($papel) { @("-u", $p.usuarios.$papel.usuario, "-P", $p.usuarios.$papel.senha) }

# Assina com $quemLe, publica com $quemEscreve e diz se a mensagem chegou.
function Chegou($quemEscreve, $quemLe, $topico) {
  $marca = "acl-" + [guid]::NewGuid().ToString("N").Substring(0, 8)
  $arq = [IO.Path]::GetTempFileName()
  $sub = Start-Process "$mosq\mosquitto_sub.exe" -PassThru -WindowStyle Hidden `
           -RedirectStandardOutput $arq `
           -ArgumentList (($base + (Cred $quemLe) + @("-t", $topico, "-C", "1", "-W", "4")) |
                          ForEach-Object { '"' + $_ + '"' })
  Start-Sleep -Milliseconds 800
  & "$mosq\mosquitto_pub.exe" @base @(Cred $quemEscreve) -t $topico -m $marca 2>$null
  $sub.WaitForExit(6000) | Out-Null
  $txt = Get-Content $arq -Raw -ErrorAction SilentlyContinue
  Remove-Item $arq -ErrorAction SilentlyContinue
  return ($txt -and $txt.Trim() -eq $marca)
}

function Conecta($extra) {   # $true se o broker aceitou a conexao
  $saida = & "$mosq\mosquitto_pub.exe" @extra -t lab/teste/ping -m x 2>&1
  return @{ ok = ($LASTEXITCODE -eq 0); msg = (($saida | Out-String).Trim() -split "`n")[0] }
}

$t = $p.topicos
$res = @()
function Registra($id, $desc, $esperado, $obtido) {
  $script:res += [pscustomobject]@{
    ID = $id; Caso = $desc; Esperado = $esperado; Obtido = $obtido
    Resultado = $(if ($esperado -eq $obtido) { "PASSOU" } else { "FALHOU" })
  }
}

# --- acessos que DEVEM funcionar --------------------------------------
Registra "A1" "teste -> teste em $($t.teste)"              "chega" $(if (Chegou "teste" "teste" $t.teste) {"chega"} else {"some"})
Registra "A2" "esp32 -> painel em $($t.dados)"             "chega" $(if (Chegou "esp32" "painel" $t.dados) {"chega"} else {"some"})
Registra "A3" "painel -> esp32 em $($t.threshold)"         "chega" $(if (Chegou "painel" "esp32" $t.threshold) {"chega"} else {"some"})
Registra "A4" "simulador -> painel em $($t.alarme)"        "chega" $(if (Chegou "simulador" "painel" $t.alarme) {"chega"} else {"some"})
# --- acessos que a ACL DEVE barrar (descarte silencioso) ---------------
Registra "B1" "esp32 tenta escrever $($t.threshold)"       "some"  $(if (Chegou "esp32" "painel" $t.threshold) {"chega"} else {"some"})
Registra "B2" "painel tenta escrever $($t.alarme)"         "some"  $(if (Chegou "painel" "admin" $t.alarme) {"chega"} else {"some"})
Registra "B3" "esp32 tenta escrever fora do ramo (aula/x)" "some"  $(if (Chegou "esp32" "admin" "aula/x") {"chega"} else {"some"})
Registra "B4" "teste tenta ler $($t.dados)"                "some"  $(if (Chegou "esp32" "teste" $t.dados) {"chega"} else {"some"})
# --- conexoes que DEVEM ser recusadas ----------------------------------
$c = Conecta ($base + @("-u", "teste", "-P", "senha-errada"))
Registra "C1" "senha errada"                     "recusa" $(if ($c.ok) {"aceita"} else {"recusa"})
$c = Conecta ($base)
Registra "C2" "sem usuario (anonimo)"            "recusa" $(if ($c.ok) {"aceita"} else {"recusa"})
$c = Conecta (@("-h", $p.host, "-p", "$($p.porta)") + (Cred "teste"))
Registra "C3" "sem TLS na porta 8883"            "recusa" $(if ($c.ok) {"aceita"} else {"recusa"})
$outraCa = Join-Path $env:TEMP "ca_falsa_teste.crt"
& "D:\Git\ucrt64\bin\openssl.exe" req -x509 -newkey rsa:2048 -nodes -keyout NUL -out $outraCa -days 1 -subj "/CN=CA-impostora" 2>$null | Out-Null
$c = Conecta (@("-h", $p.host, "-p", "$($p.porta)", "--cafile", $outraCa) + (Cred "teste"))
Registra "C4" "ca.crt de outra CA (impostor)"    "recusa" $(if ($c.ok) {"aceita"} else {"recusa"})
Remove-Item $outraCa -ErrorAction SilentlyContinue

"Perfil '$Perfil' ($($p.host):$($p.porta)) - $(Get-Date -Format 'dd/MM/yyyy HH:mm')"
$res | Format-Table -AutoSize | Out-String -Width 200
$f = @($res | Where-Object Resultado -eq "FALHOU").Count
if ($f -eq 0) { "TODOS OS $($res.Count) CASOS PASSARAM"; exit 0 } else { "$f CASO(S) FALHARAM" ; exit 1 }
