"""
montar_fluxo.py - gera nodered/fluxo_alarme.json (painel do alarme IoT).

O JSON de um fluxo do Node-RED e ilegivel para escrever a mao (codigo
JavaScript dentro de strings). Este script monta o mesmo fluxo a partir de
codigo legivel. Depois de gerado, o fluxo pode ser editado no proprio
Node-RED; rodar este script de novo SOBRESCREVE essas edicoes.

Nada secreto aqui: endereco, usuario, senha, CA e topicos entram como
${VARIAVEL}, preenchidas por iniciar_node_red.ps1 a partir do perfil ativo.

Uso: D:\\iot\\ferramentas\\venv\\Scripts\\python.exe montar_fluxo.py
"""
import json
from pathlib import Path

ABA = "aba_alarme"
nos: list[dict] = []


def no(id_, tipo, **campos):
    d = {"id": id_, "type": tipo, **campos}
    nos.append(d)
    return d


def fluxo(id_, tipo, x, y, fios=None, **campos):
    """No dentro da aba, com posicao e ligacoes (lista de listas de ids)."""
    return no(id_, tipo, z=ABA, x=x, y=y, wires=fios if fios is not None else [], **campos)


# =====================================================================
# Aba
# =====================================================================
no(ABA, "tab", label="Alarme IoT", disabled=False,
   info="Painel do alarme de impacto IoT.\n\nCredenciais e topicos vem do perfil ativo "
        "(D:\\iot\\segredos) por variaveis de ambiente: iniciar com nodered\\iniciar_node_red.ps1.")

# =====================================================================
# Broker MQTT com TLS (tudo por variavel de ambiente)
# =====================================================================
no("tls_ca", "tls-config", name="CA do perfil ativo", cert="", key="", ca="${MQTT_CA}",
   certname="", keyname="", caname="", servername="", verifyservercert=True, alpnprotocol="")
no("broker_mqtt", "mqtt-broker", name="Broker (perfil ativo)", broker="${MQTT_HOST}",
   port="${MQTT_PORTA}", tls="tls_ca", clientid="${NR_CLIENTID}", autoConnect=True, usetls=True,
   protocolVersion="4", keepalive="30", cleansession=True, autoUnsubscribe=True,
   birthTopic="", birthQos="0", birthRetain="false", birthPayload="", birthMsg={},
   closeTopic="", closeQos="0", closeRetain="false", closePayload="", closeMsg={},
   willTopic="", willQos="0", willRetain="false", willPayload="", willMsg={},
   userProps="", sessionExpiry="")

# =====================================================================
# Dashboard 2.0: base, tema, pagina e grupos
# =====================================================================
no("ui_base", "ui-base", name="Alarme IoT", path="/dashboard", appIcon="", includeClientData=True,
   acceptsClientConfig=["ui-notification", "ui-control"], showPathInSidebar=False,
   headerContent="page", navigationStyle="default", titleBarStyle="default",
   showReconnectNotification=True, notificationDisplayTime=1, showDisconnectNotification=True,
   allowInstall=False)
no("ui_tema", "ui-theme", name="Tema UFABC",
   colors={"surface": "#1F5FA8", "primary": "#1F5FA8", "bgPage": "#f4f6f9",
           "groupBg": "#ffffff", "groupOutline": "#d9d9e0"},
   sizes={"density": "default", "pagePadding": "12px", "groupGap": "12px",
          "groupBorderRadius": "6px", "widgetGap": "12px"})
no("ui_pagina", "ui-page", name="Alarme de impacto", ui="ui_base", path="/alarme", icon="bell-ring",
   layout="grid", theme="ui_tema", order=1, className="", visible="true", disabled="false",
   breakpoints=[{"name": "Default", "px": "0", "cols": "3"}, {"name": "Tablet", "px": "576", "cols": "6"},
                {"name": "Small Desktop", "px": "768", "cols": "9"}, {"name": "Desktop", "px": "1024", "cols": "12"}])


def grupo(id_, nome, largura, ordem):
    no(id_, "ui-group", name=nome, page="ui_pagina", width=str(largura), height="1", order=ordem,
       showTitle=True, className="", visible="true", disabled="false", groupType="default")


grupo("g_estado", "Estado", 4, 1)
grupo("g_mag", "Magnitude", 4, 2)
grupo("g_limiar", "Limiar de alarme", 4, 3)
grupo("g_acel", "Aceleração (últimos 60 s)", 12, 4)
grupo("g_hist", "Histórico de eventos", 12, 5)

# =====================================================================
# 1. Dados: accel/xyz -> grafico, medidor e latencia
# =====================================================================
fluxo("in_dados", "mqtt in", 140, 80, [["fn_dados"]], name="dados (10 Hz)", topic="${TOPICO_DADOS}",
      qos="0", datatype="json", broker="broker_mqtt", nl=False, rap=True, rh=0, inputs=0)

FN_DADOS = r"""
// Uma mensagem {ax, ay, az, mag, ts} vira:
//  saida 1: tres pontos para o grafico (um por eixo; o topic e a serie)
//  saida 2: a magnitude para o medidor
//  saida 3: a latencia media (agora - ts) das ultimas 10 mensagens.
//           Compara DOIS relogios (PC e placa): acima de 2 s, ou negativa,
//           o provavel e relogio errado, e nao rede lenta. No Wokwi, o
//           relogio da placa para quando a simulacao e pausada.
const d = msg.payload;
if (typeof d !== "object" || d === null || typeof d.mag !== "number") {
    node.status({fill: "red", shape: "ring", text: "mensagem invalida"});
    return null;
}
const eixos = [
    {topic: "Ax", payload: d.ax},
    {topic: "Ay", payload: d.ay},
    {topic: "Az", payload: d.az}
];
const medidor = {payload: Number(d.mag.toFixed(2))};

// ts so e hora de verdade depois do NTP (ms desde 1970 > 10^12)
let latencia = null;
if (typeof d.ts === "number" && d.ts > 1e12) {
    const amostras = flow.get("lat") || [];     // zerada por "online/offline"
    amostras.push(Date.now() - d.ts);
    while (amostras.length > 10) amostras.shift();
    flow.set("lat", amostras);
    const media = amostras.reduce((a, b) => a + b, 0) / amostras.length;
    const suspeita = media > 2000 || media < -50;
    const txt = Math.abs(media) < 1000 ? Math.round(media) + " ms"
                                       : (media / 1000).toFixed(1).replace(".", ",") + " s";
    latencia = {payload: txt + (suspeita ? " (conferir relógios)" : "")};
}
node.status({fill: "green", shape: "dot", text: "|a| = " + d.mag.toFixed(2) + " g"});
return [eixos, medidor, latencia];
"""
fluxo("fn_dados", "function", 380, 80, [["ui_grafico"], ["ui_medidor"], ["ui_latencia"]],
      name="eixos, |a| e latência", func=FN_DADOS.strip(), outputs=3, timeout=0, noerr=0,
      initialize="", finalize="", libs=[])

fluxo("ui_grafico", "ui-chart", 640, 40, [[]], group="g_acel", name="gráfico Ax Ay Az",
      label="Aceleração (g)", order=1, chartType="line", category="topic", categoryType="msg",
      xAxisLabel="", xAxisProperty="", xAxisPropertyType="timestamp", xAxisType="time",
      xAxisFormat="", xAxisFormatType="auto", xmin="", xmax="", yAxisLabel="g",
      yAxisProperty="payload", yAxisPropertyType="msg", ymin="", ymax="", bins=10,
      action="append", stackSeries=False, pointShape="false", pointRadius=0, showLegend=True,
      removeOlder="60", removeOlderUnit="1", removeOlderPoints="",
      colors=["#1F5FA8", "#C45A00", "#2E7D32", "#A347E1", "#D62728", "#FF9896", "#9467BD", "#C5B0D5", "#888888"],
      textColor=["#666666"], textColorDefault=True, gridColor=["#e5e5e5"], gridColorDefault=True,
      width=12, height=6, className="", interpolation="linear")

fluxo("ui_medidor", "ui-gauge", 640, 80, [], group="g_mag", name="medidor |a|", order=1,
      value="payload", valueType="msg", width=4, height=3, gtype="gauge-half", gstyle="needle",
      title="|a|", alwaysShowTitle=False, floatingTitlePosition="top-left", units="g", icon="",
      prefix="", suffix="", min=0, max=8,
      segments=[{"from": "0", "color": "#2E7D32"}, {"from": "2.2", "color": "#F9A825"},
                {"from": "2.5", "color": "#B71C1C"}],
      sizeThickness=16, sizeGap=4, sizeKeyThickness=8, styleRounded=True, styleGlow=False, className="")

fluxo("ui_latencia", "ui-text", 640, 120, [], group="g_mag", name="latência", order=2, width=4,
      height=1, label="Latência placa → painel", format="{{msg.payload}}", layout="row-spread",
      style=False, font="", fontSize=16, color="#717171", wrapText=False, className="",
      value="payload", valueType="msg")

# =====================================================================
# 2. Status da placa (LWT): online / offline
# =====================================================================
fluxo("in_status", "mqtt in", 140, 200, [["fn_status"]], name="status (LWT)", topic="${TOPICO_STATUS}",
      qos="1", datatype="utf8", broker="broker_mqtt", nl=False, rap=True, rh=0, inputs=0)

FN_STATUS = r"""
// "online" / "offline" (o "offline" pode vir do proprio broker, pelo LWT)
const online = String(msg.payload).trim() === "online";
const hora = new Date().toLocaleTimeString("pt-BR");
flow.set("placaOnline", online);
node.status({fill: online ? "green" : "grey", shape: "dot", text: (online ? "online" : "offline") + " " + hora});
msg.payload = {online: online, desde: hora};
// saida 2: aviso para o Telegram (so na mudanca)
const antes = context.get("antes");
context.set("antes", online);
const aviso = (antes === undefined || antes === online) ? null :
    {payload: online ? "✅ Placa ONLINE novamente (" + hora + ")" : "📴 Placa OFFLINE (" + hora + ")"};
// saida 3: a cada mudanca, descarta as medidas de latencia anteriores
flow.set("lat", []);
return [msg, aviso, {payload: online ? "medindo…" : "—"}];
"""
fluxo("fn_status", "function", 380, 200, [["ui_status"], ["link_telegram"], ["ui_latencia"]], name="online/offline",
      func=FN_STATUS.strip(), outputs=3, timeout=0, noerr=0, initialize="", finalize="", libs=[])

TPL_STATUS = r"""
<template>
  <div class="caixa" :style="{ background: cor }">
    <div class="titulo">{{ titulo }}</div>
    <div class="detalhe" v-if="msg && msg.payload">desde {{ msg.payload.desde }}</div>
  </div>
</template>

<script>
export default {
  computed: {
    online () { return !!(this.msg && this.msg.payload && this.msg.payload.online) },
    temDado () { return !!(this.msg && this.msg.payload) },
    cor () { return !this.temDado ? '#9e9e9e' : (this.online ? '#2E7D32' : '#616161') },
    titulo () { return !this.temDado ? 'Placa: sem notícia' : (this.online ? 'Placa ONLINE' : 'Placa OFFLINE') }
  }
}
</script>

<style scoped>
.caixa { color: white; padding: 6px 10px; border-radius: 6px; text-align: center; height: 100%;
  box-sizing: border-box; display: flex; flex-direction: column; justify-content: center; }
.titulo { font-size: 1.2em; font-weight: bold; }
.detalhe { font-size: 0.85em; opacity: 0.9; }
</style>
"""
fluxo("ui_status", "ui-template", 640, 200, [[]], group="g_estado", page="", ui="", name="placa online/offline",
      order=2, width="4", height="2", head="", format=TPL_STATUS.strip(), storeOutMessages=True,
      passthru=False, resendOnRefresh=True, templateScope="local", className="")

# =====================================================================
# 3. Alarme: indicador, historico (persistente) e aviso para o Telegram
# =====================================================================
fluxo("in_alarme", "mqtt in", 140, 300, [["fn_alarme"]], name="alarme (retido)", topic="${TOPICO_ALARME}",
      qos="1", datatype="json", broker="broker_mqtt", nl=False, rap=True, rh=0, inputs=0)

FN_ALARME = r"""
// {estado: "ALARME"|"NORMAL", mag, limiar, n, ts}
//  saida 1: indicador (cartao vermelho/verde)
//  saida 2: tabela do historico (lista completa, mais recente primeiro)
//  saida 3: texto para o Telegram (so em alarme NOVO)
const d = msg.payload;
if (typeof d !== "object" || d === null || !d.estado) return null;

// hora: a da placa se o NTP ja sincronizou; senao, a de chegada aqui
const daPlaca = typeof d.ts === "number" && d.ts > 1e12;
const quando = new Date(daPlaca ? d.ts : Date.now());
const hora = quando.toLocaleString("pt-BR");

const indicador = {payload: {estado: d.estado, mag: d.mag, limiar: d.limiar, hora: hora}};

// A placa republica o estado a cada (re)conexao (W-09). So entra no
// historico o que for NOVO: outro numero de alarme ou outro estado.
const chave = d.n + ":" + d.estado;
const ultima = flow.get("ultimaChave", "arquivo");
if (chave === ultima) return [indicador, null, null];
flow.set("ultimaChave", chave, "arquivo");

// Republicacao de NORMAL com n = 0 (placa reiniciou): nao e evento
if (d.estado === "NORMAL" && d.n === 0) return [indicador, null, null];

const hist = flow.get("historico", "arquivo") || [];
hist.unshift({
    "Data e hora": hora + (daPlaca ? "" : " *"),
    "Evento": d.estado === "ALARME" ? "⚠ Impacto" : "Fim do alarme",
    "|a| (g)": Number(d.mag).toFixed(2),
    "Limiar (g)": Number(d.limiar).toFixed(2),
    "Nº": d.n
});
while (hist.length > 50) hist.pop();
flow.set("historico", hist, "arquivo");

let telegram = null;
if (d.estado === "ALARME") {
    telegram = {payload: "⚠️ Impacto detectado: " + Number(d.mag).toFixed(2).replace(".", ",") +
        " g às " + quando.toLocaleTimeString("pt-BR") + " (limiar " +
        Number(d.limiar).toFixed(2).replace(".", ",") + " g, alarme nº " + d.n + ")"};
}
return [indicador, {payload: hist}, telegram];
"""
fluxo("fn_alarme", "function", 380, 300, [["ui_indicador"], ["ui_historico"], ["link_telegram"]],
      name="estado e histórico", func=FN_ALARME.strip(), outputs=3, timeout=0, noerr=0,
      initialize="", finalize="", libs=[])

TPL_ALARME = r"""
<template>
  <div class="caixa" :style="{ background: cor }">
    <div class="titulo">{{ titulo }}</div>
    <div class="detalhe" v-if="temDado">
      |a| = {{ fmt(msg.payload.mag) }} g · limiar {{ fmt(msg.payload.limiar) }} g<br>{{ msg.payload.hora }}
    </div>
  </div>
</template>

<script>
export default {
  methods: {
    fmt (v) { return (typeof v === 'number') ? v.toFixed(2).replace('.', ',') : '-' }
  },
  computed: {
    temDado () { return !!(this.msg && this.msg.payload && this.msg.payload.estado) },
    alarme () { return this.temDado && this.msg.payload.estado === 'ALARME' },
    cor () { return !this.temDado ? '#9e9e9e' : (this.alarme ? '#B71C1C' : '#2E7D32') },
    titulo () { return !this.temDado ? 'Aguardando dados…' : (this.alarme ? '⚠ IMPACTO!' : '✔ Normal') }
  }
}
</script>

<style scoped>
.caixa { color: white; padding: 10px 14px; border-radius: 6px; text-align: center; transition: background 0.3s;
  height: 100%; box-sizing: border-box; display: flex; flex-direction: column; justify-content: center; }
.titulo { font-size: 1.7em; font-weight: bold; }
.detalhe { font-size: 0.9em; opacity: 0.95; margin-top: 4px; }
</style>
"""
fluxo("ui_indicador", "ui-template", 640, 280, [[]], group="g_estado", page="", ui="", name="indicador de alarme",
      order=1, width="4", height="3", head="", format=TPL_ALARME.strip(), storeOutMessages=True,
      passthru=False, resendOnRefresh=True, templateScope="local", className="")

fluxo("ui_historico", "ui-table", 640, 320, [], group="g_hist", name="histórico", label="", order=1,
      width=12, height=0, maxrows=10, passthru=False, autocols=True, showSearch=True, deselect=True,
      selectionType="none", columns=[], mobileBreakpoint="sm", mobileBreakpointType="defaults",
      action="replace", className="")

# Ao iniciar o Node-RED: mostra o historico guardado em disco
fluxo("ini_hist", "inject", 150, 380, [["fn_carrega_hist"]], name="ao iniciar", props=[],
      repeat="", crontab="", once=True, onceDelay="2", topic="")
fluxo("fn_carrega_hist", "function", 380, 380, [["ui_historico"]], name="carrega histórico",
      func='const h = flow.get("historico", "arquivo") || [];\nreturn {payload: h};',
      outputs=1, timeout=0, noerr=0, initialize="", finalize="", libs=[])

# =====================================================================
# 4. Limiar: slider -> config/<eq>/threshold (retido) e confirmacao (ack)
# =====================================================================
fluxo("in_limiar", "mqtt in", 140, 480, [["fn_limiar_in"]], name="limiar retido (sincroniza o slider)",
      topic="${TOPICO_LIMIAR}", qos="1", datatype="utf8", broker="broker_mqtt", nl=False, rap=True,
      rh=0, inputs=0)
fluxo("fn_limiar_in", "function", 420, 480, [["ui_slider"]], name="texto -> número",
      func='const v = parseFloat(String(msg.payload).replace(",", "."));\n'
           'if (!isFinite(v)) return null;\nreturn {payload: v};',
      outputs=1, timeout=0, noerr=0, initialize="", finalize="", libs=[])

fluxo("ui_slider", "ui-slider", 640, 480, [["fn_limiar_out"]], group="g_limiar", name="slider do limiar",
      label="Limiar (g)", tooltip="", order=1, width=4, height=1, passthru=False, outs="end",
      topic="topic", topicType="msg", thumbLabel="true", showTicks="false", min=1.2, max=8, step=0.1,
      className="", iconPrepend="", iconAppend="", color="", colorTrack="", colorThumb="",
      showTextField=True)

FN_LIMIAR_OUT = r"""
// Slider -> pedido de novo limiar. "Comandar nao e confirmar": fica
// PENDENTE ate a placa responder no topico threshold/ack.
const v = Number(msg.payload);
if (!isFinite(v)) return null;
const pedido = v.toFixed(2);
flow.set("limiarPedido", pedido);
node.status({fill: "yellow", shape: "ring", text: "pedido " + pedido + " g"});
return [
    {payload: pedido},                                                  // MQTT (retido)
    {payload: "⏳ pedido " + pedido.replace(".", ",") + " g, aguardando a placa…"}   // texto
];
"""
fluxo("fn_limiar_out", "function", 860, 480, [["out_limiar"], ["ui_ack"]], name="pedido de limiar",
      func=FN_LIMIAR_OUT.strip(), outputs=2, timeout=0, noerr=0, initialize="", finalize="", libs=[])
fluxo("out_limiar", "mqtt out", 1080, 460, None, name="config/<eq>/threshold", topic="${TOPICO_LIMIAR}",
      qos="1", retain="true", respTopic="", contentType="", userProps="", correl="", expiry="",
      broker="broker_mqtt")
del nos[-1]["wires"]   # "mqtt out" nao tem saida

fluxo("in_ack", "mqtt in", 140, 560, [["fn_ack"]], name="ack da placa", topic="${TOPICO_ACK}",
      qos="1", datatype="json", broker="broker_mqtt", nl=False, rap=True, rh=0, inputs=0)
FN_ACK = r"""
// {limiar, aceito, ts}: o que a placa REALMENTE aplicou
const d = msg.payload;
if (typeof d !== "object" || d === null || typeof d.limiar !== "number") return null;
const lim = d.limiar.toFixed(2).replace(".", ",");
const txt = d.aceito ? "✔ placa aplicou " + lim + " g"
                     : "✖ placa recusou o pedido; continua em " + lim + " g";
node.status({fill: d.aceito ? "green" : "red", shape: "dot", text: txt});
// medidor: faixa amarela a partir do rearme (L - 0,3) e vermelha a partir do limiar
const L = d.limiar, H = Math.min(0.3, Math.max(L - 1.1, 0));
const faixas = {ui_update: {segments: [
    {from: 0, color: "#2E7D32"}, {from: Number((L - H).toFixed(2)), color: "#F9A825"},
    {from: L, color: "#B71C1C"}]}};
return [{payload: txt}, faixas];
"""
fluxo("fn_ack", "function", 380, 560, [["ui_ack"], ["ui_medidor"]], name="confirmação",
      func=FN_ACK.strip(), outputs=2, timeout=0, noerr=0, initialize="", finalize="", libs=[])
fluxo("ui_ack", "ui-text", 640, 560, [], group="g_limiar", name="confirmação do limiar", order=2,
      width=4, height=1, label="", format="{{msg.payload}}", layout="row-left", style=False, font="",
      fontSize=16, color="#717171", wrapText=True, className="", value="payload", valueType="msg")

# =====================================================================
# 5. Telegram: token e chat_id por variavel de ambiente
#    (D:\iot\segredos\telegram.json -> iniciar_node_red.ps1)
# =====================================================================
no("bot_telegram", "telegram bot", botname="alarme_ufabc_bot", usernames="", chatids="",
   baseapiurl="", testenvironment=False, updatemode="none", addressfamily="4",
   pollinterval="300", usesocks=False, sockshost="", socksprotocol="socks5", socksport="6667",
   socksusername="anonymous", sockspassword="", bothost="", botpath="", localbotport="8443",
   publicbotport="8443", privatekey="", certificate="", useselfsignedcertificate=False,
   sslterminated=False, verboselogging=False)

FN_TELEGRAM = r"""
// Recebe um texto (alarme ou online/offline) e monta a mensagem do Telegram.
// Limite: no maximo 1 aviso de IMPACTO a cada 30 s. Os impactos suprimidos
// sao contados e citados no proximo aviso (nao somem em silencio).
// Avisos de placa online/offline passam sempre.
const chat = env.get("TELEGRAM_CHAT");
if (!chat || chat === "0") {
    node.status({fill: "red", shape: "ring", text: "sem chat_id (telegram.json)"});
    return null;
}
const texto = String(msg.payload);
const ehImpacto = texto.indexOf("Impacto") >= 0;
let saida = texto;
if (ehImpacto) {
    const agora = Date.now();
    const ultimo = context.get("ultimoEnvio") || 0;
    if (agora - ultimo < 30000) {
        const n = (context.get("suprimidos") || 0) + 1;
        context.set("suprimidos", n);
        node.status({fill: "yellow", shape: "ring", text: n + " suprimido(s) (limite 30 s)"});
        return null;
    }
    const sup = context.get("suprimidos") || 0;
    if (sup > 0) saida += "\n(+" + sup + " impacto(s) nos últimos 30 s sem aviso)";
    context.set("suprimidos", 0);
    context.set("ultimoEnvio", agora);
}
node.status({fill: "green", shape: "dot", text: "enviado " + new Date().toLocaleTimeString("pt-BR")});
return {payload: {chatId: Number(chat), type: "message", content: saida}};
"""
fluxo("link_telegram", "function", 880, 260, [["tg_envia"]], name="Telegram (limite 30 s)",
      func=FN_TELEGRAM.strip(), outputs=1, timeout=0, noerr=0, initialize="", finalize="", libs=[])
fluxo("tg_envia", "telegram sender", 1100, 260, [[]], name="envia ao Telegram", bot="bot_telegram",
      haserroroutput=False, outputs=1)

saida = Path(__file__).resolve().parent / "fluxo_alarme.json"
saida.write_text(json.dumps(nos, ensure_ascii=False, indent=4), encoding="utf-8")
print(f"{saida.name}: {len(nos)} nós")
