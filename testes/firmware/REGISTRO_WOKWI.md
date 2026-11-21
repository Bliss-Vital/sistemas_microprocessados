# Registro de testes: firmware no Wokwi (Fase 1)

Simulação em wokwi.com com o ESP32 DevKit V1, o MPU6050, os LEDs, o buzzer e o botão (`wokwi/diagram.json`).

- **Arquivos:** gerados por `wokwi\preparar_wokwi.ps1`.
- **Broker:** público `broker.hivemq.com:1883`, sem TLS e sem senha.
- **Tópicos:** com o prefixo único `ufabc-db33092c/`.

> Nunca usar no Wokwi as credenciais do perfil `local` ou `turma`: o projeto do Wokwi é público.

| # | Teste | Esperado | Obtido (21/11) | OK |
|---|---|---|---|---|
| W-01 | Partida | `WHO_AM_I = 0x68`, calibração, Wi-Fi, MQTT conectado | `[mpu] WHO_AM_I = 0x68 (MPU6050); escala +-8 g; 100 Hz` · `[calib] offsets 0.000` · `[wifi] conectado, IP 10.10.0.2` · `[mqtt] conectado; status=online` | [x] |
| W-02 | Comando `teste` (meio-seno de +4 g, 50 ms) | `IMPACTO`, fim após 3 s, rearme após 5 s; pico igual ao do teste no PC (4,30 g, D05) | `IMPACTO! \|a\| = 4.29 g` → `fim do alarme` → `rearmado` (2 vezes) | [x] |
| W-03 | Controles deslizantes X, Y e Z no máximo (2 g cada) | alarme enquanto \|a\| > 2,2 g | `IMPACTO! \|a\| = 3.26 g`; `estado=ALARME \|a\|=3.46 g`; o alarme terminou só ao baixar os controles | [x] |
| W-04 | Comando `estado` | sem amostras perdidas nem erros de I2C; NTP | `alarmes=3 perdidas=0 erros_i2c=0` · `wifi=ok mqtt=ok relogio=NTP heap_livre=196740` | [x] |
| W-05 | Limiar `3` publicado no painel (MQTT Explorer, retido) | aplicado + ack | `[mqtt] ... threshold = "3"` → `[alarme] limiar 3.00 g aplicado` | [x] |
| W-06 | Limiar `abc` | rejeitado; limiar anterior mantido | `[alarme] limiar nan g REJEITADO` | [x] |
| W-07 | Árvore no MQTT Explorer (`ufabc-db33092c/#`) | `accel/xyz` a 10 Hz, `status=online`, `alarme`, `threshold/ack` | `sensor/eq01`: `status = online`, `accel` (3884 mensagens), `threshold/ack = {"limiar":2.50,"aceito":true,...}`; `config/eq01/threshold = 2.5` (retido) | [x] |
| W-08 | Estabilidade da conexão MQTT | sem `conexao perdida` | 1ª rodada: uma reconexão sem motivo registrado. Correção: Client ID aleatório no modo Wokwi (todas as placas do Wokwi têm o mesmo MAC) + log do motivo da queda. 2ª rodada: **nenhuma queda**. | [x] |
| W-09 | **Defeito achado no W-07:** `alarme` retido desatualizado | o tópico retido reflete o estado atual | **Falhou:** mostrava `{"estado":"ALARME",...,"n":3,"ts":1795300591040}` da 1ª simulação, ~16 min mais velho que o `ack`. O `NORMAL` ficou na fila durante uma reconexão e se perdeu ao parar a simulação. **Correção:** a cada (re)conexão, depois de esvaziar a fila, a placa republica o estado atual. *Repetir:* parar a simulação durante um alarme, rodar de novo e conferir `estado: NORMAL`. | [ ] |
