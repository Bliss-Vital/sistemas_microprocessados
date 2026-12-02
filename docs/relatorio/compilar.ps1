# =====================================================================
# compilar.ps1 - compila um relatorio no formato HardwareX
# Uso:  .\compilar.ps1                      compila modelo_hardwarex.tex
#       .\compilar.ps1 relatorio_final      compila relatorio_final.tex
# Sequencia: pdflatex -> bibtex -> pdflatex -> pdflatex
# Usa o pdflatex do PATH (MiKTeX); se nao achar, tenta o TeX Live em D:.
# =====================================================================
param([string]$Nome = "modelo_hardwarex")
$Nome = [IO.Path]::GetFileNameWithoutExtension($Nome)

$pdflatex = (Get-Command pdflatex -ErrorAction SilentlyContinue).Source
$bibtex   = (Get-Command bibtex   -ErrorAction SilentlyContinue).Source
if (-not $pdflatex) {
  $pdflatex = "D:\texlive\2026\bin\windows\pdflatex.exe"
  $bibtex   = "D:\texlive\2026\bin\windows\bibtex.exe"
}

Push-Location $PSScriptRoot
try {
  if (-not (Test-Path "$Nome.tex")) { Write-Host "ERRO  $Nome.tex nao existe"; exit 1 }
  $passos = @(
    @($pdflatex, @("-interaction=nonstopmode", "-halt-on-error", "$Nome.tex")),
    @($bibtex,   @($Nome)),
    @($pdflatex, @("-interaction=nonstopmode", "-halt-on-error", "$Nome.tex")),
    @($pdflatex, @("-interaction=nonstopmode", "-halt-on-error", "$Nome.tex"))
  )
  foreach ($p in $passos) {
    & $p[0] @($p[1]) *> $null
    if ($LASTEXITCODE -ne 0) {
      Write-Host "ERRO  $(Split-Path $p[0] -Leaf) falhou em $Nome"
      if (Test-Path "$Nome.log") {
        Select-String -Path "$Nome.log" -Pattern '^!' -Context 0, 4 | Select-Object -First 2 | ForEach-Object { $_.ToString() }
      }
      if (Test-Path "$Nome.blg") { Get-Content "$Nome.blg" -Tail 10 }
      exit 1
    }
  }
  $pag = Select-String -Path "$Nome.log" -Pattern 'Output written on .*\((\d+) pages?' |
         ForEach-Object { $_.Matches[0].Groups[1].Value }
  $pend = @(Select-String -Path "$Nome.tex" -Pattern '\\todo\{' -AllMatches |
            ForEach-Object { $_.Matches.Count } | Measure-Object -Sum).Sum
  Write-Host ("OK    {0}.pdf  {1} paginas  {2} pendencias \todo no .tex" -f $Nome, $pag, [int]$pend)
  Remove-Item "$Nome.*" -Include *.aux, *.log, *.out, *.bbl, *.blg, *.spl -ErrorAction SilentlyContinue
} finally { Pop-Location }
