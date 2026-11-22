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

## Telegram

**Configuração:**
- bot `@alarme_ufabc_bot`, criado no BotFather;
- token e `chat_id` em `D:\iot\segredos\telegram.json`, preenchido por `nodered\configurar_telegram.ps1`, que não mostra o token na tela;
- no Node-RED, os dois entram por `${TELEGRAM_TOKEN}` e `env.get("TELEGRAM_CHAT")`.

| # | Teste | Esperado | Obtido (21/11) | OK |
|---|---|---|---|---|
| TG-01 | Token e `chat_id` (`configurar_telegram.ps1`) | token válido; `chat_id` descoberto; mensagem de teste | `Token OK: bot @alarme_ufabc_bot` · `chat_id encontrado` (1ª tentativa: 0 mensagens no `getUpdates`; deu certo depois de uma mensagem nova ao bot) · `Mensagem de teste enviada` → chegou no Telegram | [x] |
| TG-02 | Impacto no simulador → Node-RED → Telegram | "⚠️ Impacto detectado: …" | simulador `IMPACTO! \|a\| = 4.28 g` → chegou "⚠️ Impacto detectado: 4,28 g às 21:26…" | [x] |
| TG-03 | Simulador sai → aviso de placa offline | "📴 Placa OFFLINE" | chegou | [x] |
| TG-04 | Limite de 1 aviso de impacto a cada 30 s | 2º impacto em menos de 30 s não gera aviso; o aviso seguinte cita "(+1 impacto(s)…)" | 1º impacto: aviso chegou; 2º (~10 s depois): alarme no painel, **nenhum** aviso; 3º (depois de 30 s): aviso com "(+1 impacto(s) nos últimos 30 s sem aviso)" (21/11, conferido pelo usuário no celular) | [x] |
| TG-05 | Fluxo sem segredos | nenhuma senha ou token no `fluxo_alarme.json` | só `"sockspassword": ""` (campo vazio de proxy); `fluxo_alarme_cred.json` só com `${...}` e ignorado pelo git | [x] |
