"""
preparar_codigo.py - copia para docs/estudo/_codigo/ versoes ASCII dos
arquivos de codigo que tem acentos/emojis, para o pacote listings do LaTeX
(pdflatex) conseguir mostra-los. As linhas continuam as mesmas (a
numeracao no PDF bate com o arquivo real). Chamado por compilar_pdfs.ps1.
"""
import unicodedata
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent.parent
DESTINO = Path(__file__).resolve().parent / "_codigo"
ARQUIVOS = ["nodered/montar_fluxo.py"]

TROCAS = {
    "→": "->", "✅": "[ok]", "\U0001F4F4": "[off]", "⚠": "[!]", "️": "",
    "✔": "[v]", "✖": "[x]", "⏳": "[...]", "·": ".", "…": "...",
    "º": "o", "ª": "a",
}


def ascii(texto: str) -> str:
    for k, v in TROCAS.items():
        texto = texto.replace(k, v)
    sem_acento = unicodedata.normalize("NFKD", texto).encode("ascii", "ignore").decode()
    return sem_acento


DESTINO.mkdir(exist_ok=True)
for rel in ARQUIVOS:
    origem = RAIZ / rel
    (DESTINO / origem.name).write_text(ascii(origem.read_text(encoding="utf-8")), encoding="ascii")
    print(f"_codigo/{origem.name}")
