"""
verificar_conexao.py - confere, elo por elo, o teste online com o Wokwi:

  Wokwi --1883--> broker.hivemq.com --TLS 8883--> Node-RED (painel, Telegram)

  1. broker publico, porta 1883 (a do Wokwi e do MQTT Explorer)
  2. broker publico, porta 8883 com TLS e o ca.crt do perfil 'wokwi' (a do Node-RED)
  3. ida e volta de uma mensagem (publica num topico de teste e recebe)
  4. placa do Wokwi: status = online
  5. placa do Wokwi: accel/xyz chegando ao vivo
  6. Node-RED: painel aberto em 127.0.0.1:1880
  7. (so com --limiar) envia o limiar atual e espera o ack da placa

Nao muda nada na placa: o item 7 reenvia o MESMO limiar que ja esta retido.
Uso:
  D:\\iot\\ferramentas\\venv\\Scripts\\python.exe verificar_conexao.py [--limiar]
"""
import argparse
import json
import ssl
import sys
import time
import urllib.request
import uuid
from pathlib import Path

import paho.mqtt.client as mqtt

PERFIL = Path(r"D:\iot\segredos\perfis\wokwi\perfil.json")
ESCUTA_S = 10       # tempo contando accel/xyz
PRAZO_S = 15        # o broker publico as vezes demora ~10 s na 1a assinatura

falhas = 0


def mostra(ok, nome, detalhe="", dica=""):
    global falhas
    if not ok:
        falhas += 1
    print(f"[{'OK' if ok else 'FALHOU'}] {nome}{': ' + detalhe if detalhe else ''}", flush=True)
    if not ok and dica:
        print(f"         -> {dica}", flush=True)
    return ok


def novo_cliente():
    return mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id="verif-" + uuid.uuid4().hex[:8])


def conecta(c, host, porta):
    """Conecta e espera o CONNACK. Devolve (ok, detalhe)."""
    estado = {}
    c.on_connect = lambda cl, u, f, rc, p: estado.setdefault("rc", rc)
    try:
        c.connect(host, porta, keepalive=30)
    except (OSError, ssl.SSLError) as e:
        return False, str(e)
    c.loop_start()
    fim = time.time() + PRAZO_S
    while "rc" not in estado and time.time() < fim:
        time.sleep(0.05)
    if "rc" not in estado:
        return False, "sem resposta do broker"
    return not estado["rc"].is_failure, str(estado["rc"])


def espera(cond, prazo=PRAZO_S):
    fim = time.time() + prazo
    while not cond() and time.time() < fim:
        time.sleep(0.05)
    return cond()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--limiar", action="store_true", help="testa tambem PC -> placa (reenvia o limiar atual)")
    args = ap.parse_args()
    if not PERFIL.exists():
        print(f"Falta {PERFIL}")
        return 1
    p = json.loads(PERFIL.read_text(encoding="utf-8"))
    host, t = p["host"], p["topicos"]
    prefixo = t["dados"].split("/")[0]
    t_teste = f"{prefixo}/verificacao/{uuid.uuid4().hex[:8]}"
    rede = "internet? Kaspersky? outra rede (ex.: hotspot)?"

    # 1. porta do Wokwi e do Explorer
    recebido = {"dados": 0, "status": None, "limiar": None, "ack": 0, "teste": False}
    c = novo_cliente()

    def ao_receber(cl, u, m):
        txt = m.payload.decode("utf-8", "replace")
        if m.topic == t["dados"]:
            recebido["dados"] += 1
        elif m.topic == t["status"]:
            recebido["status"] = txt
        elif m.topic == t["threshold"]:
            recebido["limiar"] = txt
        elif m.topic == t["ack"] and not m.retain:
            recebido["ack"] += 1
            recebido["ack_txt"] = txt
        elif m.topic == t_teste:
            recebido["teste"] = True
    c.on_message = ao_receber
    ok, d = conecta(c, host, 1883)
    if not mostra(ok, f"1. {host}:1883 (sem TLS)", d, rede):
        return 1
    c.subscribe([(f"{prefixo}/#", 1)])

    # 2. porta do Node-RED
    c2 = novo_cliente()
    c2.username_pw_set(p["usuarios"]["painel"]["usuario"], p["usuarios"]["painel"]["senha"])
    try:
        c2.tls_set(ca_certs=p["ca"])
        ok, d = conecta(c2, host, p["porta"])
    except (OSError, ssl.SSLError) as e:
        ok, d = False, str(e)
    mostra(ok, f"2. {host}:{p['porta']} (TLS, ca.crt do perfil)", d, "ca.crt do perfil wokwi ou antivirus; " + rede)
    c2.loop_stop()
    c2.disconnect()

    # 3. ida e volta
    c.publish(t_teste, "oi", qos=1)
    ok = espera(lambda: recebido["teste"])
    mostra(ok, "3. ida e volta de uma mensagem", "recebida" if ok else "nao voltou",
           "broker publico lento: rode de novo em 1 min")

    # 4 e 5. placa do Wokwi
    espera(lambda: recebido["status"] is not None)
    ok = recebido["status"] == "online"
    mostra(ok, "4. placa do Wokwi", f"status = {recebido['status']}",
           "simulacao parada, aba escondida ou Wi-Fi do Wokwi travado: parar e iniciar de novo")
    antes = recebido["dados"]
    espera(lambda: recebido["dados"] > antes)      # tolera uma reconexao da placa
    antes = recebido["dados"]
    time.sleep(ESCUTA_S)
    n = recebido["dados"] - antes
    mostra(n > 0, "5. dados ao vivo (accel/xyz)", f"{n} mensagens em {ESCUTA_S} s ({n / ESCUTA_S:.1f}/s)",
           "a placa nao esta publicando (ver o Serial do Wokwi)")

    # 6. Node-RED
    try:
        with urllib.request.urlopen("http://127.0.0.1:1880/dashboard", timeout=5) as r:
            ok, d = r.status == 200, f"HTTP {r.status}"
    except OSError as e:
        ok, d = False, str(getattr(e, "reason", e))
    mostra(ok, "6. Node-RED: painel em 127.0.0.1:1880", d, r"nodered\iniciar_node_red.ps1 -Perfil wokwi")

    # 7. PC -> placa
    if args.limiar:
        valor = recebido["limiar"] or "2.5"
        n0 = recebido["ack"]
        c.publish(t["threshold"], valor, qos=1, retain=True)
        ok = espera(lambda: recebido["ack"] > n0)
        mostra(ok, f"7. limiar {valor} enviado", "ack " + recebido.get("ack_txt", "") if ok else "sem ack",
               "a placa nao respondeu (itens 4 e 5 precisam estar OK)")

    c.loop_stop()
    c.disconnect()
    print("\nTUDO CERTO" if falhas == 0 else f"\n{falhas} item(ns) com problema: resolva o PRIMEIRO da lista e rode de novo")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())
