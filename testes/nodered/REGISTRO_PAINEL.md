# Registro de testes: painel Node-RED (Fase 2)

**Montagem:**
- broker local com TLS (`broker_local\iniciar_broker_local.ps1`);
- Node-RED com `nodered\iniciar_node_red.ps1` (perfil `local`, usuário `painel`);
- simulador da placa (`simulador\rodar_simulador.ps1`).

**Painel:** http://127.0.0.1:1880/dashboard

| # | Teste | Esperado | Obtido (21/11) | OK |
|---|---|---|---|---|
| P-01 | Conexão do Node-RED (TLS + login por variáveis de ambiente) | conectado, sem senha no fluxo | log: `Connected to broker: nodered-eq01-d9c4@mqtts://127.0.0.1:8883`. Broker: `u'painel'`, assinando `accel/xyz`, `status`, `alarme`, `config/eq01/threshold` e `threshold/ack`. `fluxo_alarme_cred.json` só com `${MQTT_USUARIO}`/`${MQTT_SENHA}` | [x] |
| P-02 | Histórico persistente | evento gravado em disco | `context\aba_alarme\flow.json` com `⚠ Impacto 4.30` e `Fim do alarme` | [x] |
| P-03 | Painel em repouso | cartões verdes, medidor ~1 g, gráfico Ax/Ay/Az, histórico | confirmado na tela | [x] |
| P-04 | Impacto (`i` no simulador) | cartão vermelho por 3 s, pico no gráfico, linha nova no histórico, debug "→ Telegram" | confirmado na tela | [x] |
| P-05 | Limiar 3,0 pelo slider | "⏳ pedido…" → "✔ placa aplicou 3,00 g"; simulador aplica; faixas do medidor mudam | confirmado na tela | [x] |
| P-06 | Placa sai (`q`) e volta | "Placa OFFLINE" → "Placa ONLINE" | confirmado na tela | [x] |
| P-07 | Vibração em cima do limiar (`v`) | um único alarme, que fica ligado (histerese) | confirmado na tela | [x] |

P-03 a P-07: conferidos visualmente pelo usuário em 21/11, sem prints.
