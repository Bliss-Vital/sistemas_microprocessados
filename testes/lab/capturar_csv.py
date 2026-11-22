"""
capturar_csv.py - grava amostras REAIS do sensor (comando "csv" do firmware)
em docs/dados/lab_<data>_<rotulo>.csv, para calibrar a deteccao.

Uso (com a placa ligada no USB e o Monitor Serial da IDE FECHADO):
  D:\\iot\\ferramentas\\venv\\Scripts\\python.exe capturar_csv.py --listar
  D:\\iot\\ferramentas\\venv\\Scripts\\python.exe capturar_csv.py --porta COM5 --segundos 30 --rotulo repouso
Rotulos sugeridos: repouso, leve, media, forte, mesa, queda (o que foi feito
durante a captura). No fim mostra um resumo: pico, ruido e alarmes.
"""
import argparse
import datetime as dt
import math
import sys
import time
from pathlib import Path

import serial
import serial.tools.list_ports

DADOS = Path(__file__).resolve().parent.parent.parent / "docs" / "dados"
CABECALHO = "t_ms,ax,ay,az,mag_bruta,mag_filtrada,estado"


def listar():
    portas = list(serial.tools.list_ports.comports())
    if not portas:
        print("Nenhuma porta serial. A placa esta no USB? (cabo de DADOS, nao so de carga)")
    for p in portas:
        dica = ""
        texto = f"{p.description} {p.manufacturer or ''}".upper()
        if any(c in texto for c in ("CP210", "CH340", "CH910", "USB-SERIAL", "SILICON LABS", "WCH")):
            dica = "  <- provavelmente a placa"
        print(f"{p.device:8} {p.description}{dica}")


def esperar_placa(s: serial.Serial, limite=10.0) -> bool:
    """Abrir a porta pode reiniciar a placa (DTR). Espera ela responder."""
    fim = time.time() + limite
    proximo = 0.0
    while time.time() < fim:
        if time.time() >= proximo:
            s.write(b"estado\n")
            proximo = time.time() + 2
        linha = s.readline().decode("utf-8", errors="replace").strip()
        if linha.startswith("estado="):
            print(f"[placa] {linha}")
            return True
    return False


def main():
    ap = argparse.ArgumentParser(description="Captura de dados reais do MPU6050 pelo Serial")
    ap.add_argument("--listar", action="store_true", help="lista as portas seriais")
    ap.add_argument("--porta", help="ex.: COM5")
    ap.add_argument("--segundos", type=int, default=30)
    ap.add_argument("--rotulo", default="captura", help="o que foi feito: repouso, leve, forte...")
    a = ap.parse_args()
    if a.listar or not a.porta:
        listar()
        if not a.porta:
            print("\nInforme a porta com --porta COMx")
        return

    s = serial.Serial()
    s.port, s.baudrate, s.timeout = a.porta, 115200, 0.5
    s.dtr = False      # tenta nao reiniciar a placa ao abrir
    s.rts = False
    try:
        s.open()
    except serial.SerialException as e:
        sys.exit(f"Nao abriu {a.porta}: {e}\n(O Monitor Serial da IDE esta aberto? Feche-o.)")

    if not esperar_placa(s):
        sys.exit("A placa nao respondeu ao comando 'estado' em 10 s. Firmware gravado? Porta certa?")

    DADOS.mkdir(parents=True, exist_ok=True)
    nome = DADOS / f"lab_{dt.datetime.now():%Y%m%d_%H%M%S}_{a.rotulo}.csv"
    s.reset_input_buffer()
    s.write(f"csv {a.segundos}\n".encode())
    print(f"[csv] capturando {a.segundos} s em {nome.name} ... (faca agora: {a.rotulo})")

    linhas, picos, alarmes, mags = 0, 0.0, 0, []
    estado_ant = 0
    gravando = False
    fim = time.time() + a.segundos + 10
    with nome.open("w", encoding="utf-8", newline="\n") as f:
        while time.time() < fim:
            t = s.readline().decode("utf-8", errors="replace").strip()
            if not t:
                continue
            if t.startswith("# csv inicio"):
                f.write(f"# {t[2:]}, rotulo={a.rotulo}\n")
                continue
            if t == CABECALHO:
                f.write(t + "\n")
                gravando = True
                continue
            if t.startswith("# csv fim"):
                break
            if not gravando or not t[0].isdigit():
                if t.startswith("["):
                    print(f"  {t}")          # mensagens do firmware (alarme, mqtt...)
                continue
            partes = t.split(",")
            if len(partes) != 7:
                continue
            f.write(t + "\n")
            linhas += 1
            mag = float(partes[4])
            mags.append(mag)
            picos = max(picos, mag)
            est = int(partes[6])
            if est == 2 and estado_ant != 2:
                alarmes += 1
            estado_ant = est
            if linhas % 500 == 0:
                print(f"  {linhas // 100} s ...")
    s.write(b"csv 0\n")
    s.close()

    if not mags:
        sys.exit("Nenhuma amostra recebida.")
    media = sum(mags) / len(mags)
    desvio = math.sqrt(sum((m - media) ** 2 for m in mags) / len(mags))
    print(f"\n[csv] {linhas} amostras ({linhas / 100:.1f} s) -> {nome}")
    print(f"      |a| media {media:.3f} g, desvio {desvio:.4f} g (ruido), pico {picos:.2f} g, alarmes {alarmes}")
    if linhas < a.segundos * 100 * 0.95:
        print("      ATENCAO: faltaram amostras (cabo, porta ou Serial ocupado).")


if __name__ == "__main__":
    main()
