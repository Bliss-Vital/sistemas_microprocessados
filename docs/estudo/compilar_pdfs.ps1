# =====================================================================
# compilar_pdfs.ps1 - recompila os PDFs de estudo (pdflatex, 2 passadas)
# Uso:  .\compilar_pdfs.ps1                 todos de "Fase 1"
#       .\compilar_pdfs.ps1 "Fase 0"        outra pasta
#       .\compilar_pdfs.ps1 "Fase 1" 11*    so alguns
# Os trechos de codigo sao lidos dos arquivos reais: rodar de novo
# sempre que o codigo mudar.
# =====================================================================
param([string]$Pasta = "Fase 1", [string]$Filtro = "*")
$tex = "D:\texlive\2026\bin\windows\pdflatex.exe"
$dir = Join-Path $PSScriptRoot $Pasta
$falhas = 0
# copias ASCII do codigo com acentos/emojis (o listings do pdflatex nao os aceita)
& "D:\iot\ferramentas\venv\Scripts\python.exe" (Join-Path $PSScriptRoot "preparar_codigo.py") | Out-Null
Push-Location $dir
try {
  foreach ($f in Get-ChildItem -Filter "$Filtro.tex") {
    $ok = $true
    foreach ($i in 1, 2) {
      & $tex -interaction=nonstopmode -halt-on-error $f.Name *> $null
      if ($LASTEXITCODE -ne 0) { $ok = $false; break }
    }
    $log = [IO.Path]::ChangeExtension($f.Name, ".log")
    if ($ok) {
      $pag = (Select-String -Path $log -Pattern 'Output written on .*\((\d+) pages?' | ForEach-Object { $_.Matches[0].Groups[1].Value })
      $ov = @(Select-String -Path $log -Pattern '^Overfull \\hbox \((\d+\.\d+)pt' | Where-Object { [double]$_.Matches[0].Groups[1].Value -gt 5 }).Count
      Write-Host ("OK    {0,-28} {1,2} paginas{2}" -f $f.Name, $pag, $(if ($ov) { "  ($ov linhas largas)" } else { "" }))
    } else {
      $falhas++
      Write-Host "ERRO  $($f.Name)"
      Select-String -Path $log -Pattern '^!' -Context 0, 4 | Select-Object -First 2 | ForEach-Object { $_.ToString() }
    }
    Remove-Item ([IO.Path]::ChangeExtension($f.Name, "*")) -Include *.aux, *.log, *.out, *.toc -ErrorAction SilentlyContinue
  }
} finally { Pop-Location }
exit $falhas
