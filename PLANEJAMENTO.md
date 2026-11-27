# Planejamento — Sistema IoT de Alarme de Impacto

**Disciplina:** Sistemas Microprocessados (UFABC) · Prof. Luiz Almeida
**Cadeia do sistema (desde 27/11):** MPU6050 (GY-521) → ESP32 DevKit V1 (WROOM-32) → MQTT no **servidor do laboratório** (Mosquitto 2.0.22 no notebook, roteiro 6 do professor: 1883 para a placa, 9001 WebSocket para a página) → Node-RED (dashboard) + página `alarme.html`, com LED e buzzer locais. *(Antes: Mosquitto na OCI/TLS 8883 + Telegram; o Telegram saiu do projeto em 27/11.)*

> **Como usar este arquivo:** marque `[x]` ao concluir cada item. Ao lado do que exige evidência
> está escrito **Evidência:**. Esse é o método dos manuais: nenhuma camada está pronta sem
> uma prova observável, e cada etapa acrescenta só uma camada. Registre datas e problemas
> no *Diário de bordo*, no fim do arquivo. Ele vira matéria-prima do relatório.

---

## 0. Datas que não mudam

| Data | Evento | Peso |
|---|---|---|
| Qua 25/11 · 19h | Lab: Projeto 3 — alarme, histerese, Telegram | — |
| Qua 02/12 · 19h | Lab: Projeto 4 — dashboard, robustez, vídeo | — |
| **Sex 04/12 · 21h** | **Checkpoint:** estado do firmware, do MQTT e do dashboard | — |
| **Qua 09/12 · 19h** | **Demonstração ao vivo na bancada** (a equipe leva a bancada montada) | **15%** |
| **Sex 11/12 · 21h** | **Apresentação** (slides em LaTeX/Beamer) + relatório em LaTeX | **10%** |

**Checklist de avaliação da demonstração:** leitura do sensor · filtragem · detecção com histerese ·
MQTT · dashboard · notificação · robustez à queda de rede. Há também uma sessão de perguntas
sobre o firmware e a arquitetura.

---

## 1. Material do professor e o que cada um cobre

| Pasta | Conteúdo | Uso no projeto |
|---|---|---|
| `MosquittoWindowsDiagnósticoESP32/` | Manual MQTT no Windows v1.8, Guia Rápido, Guia Casa/Lab, Manual de Diagnóstico, `MqttEsp32Mosquitto.ino` | Projeto 1: broker no PC, ESP32 por Wi-Fi, diagnóstico de firewall (`mqtt -2`). Serve de **plano B**: broker local, sem internet. |
| `Manual_Minha_VPS_MQTT/` | Manual "Seu Broker MQTT na Nuvem" v1.1, scripts da VPS, `teste_sem_instalar.py`, `fluxo_teste_vps.json`, `esp32_mqtt_vps.ino` + `config.example.h` | Escada de validação E0–E10. TLS 8883 com `ca.crt`, usuários e ACL, **LWT `/online`**, padrão `config.h` (segredos fora do código), limites de carga (§12.2), Dashboard 2.0 (§10.4). |
| `Manual_NodeRED_Teste/` | Manual "Primeira Aplicação no Node-RED" v1.4, `fluxo_teste.json` | Fluxo de teste do **broker da turma**: TLS 8883, usuário do "cartão", tópicos `alunos/alunoXX/...`, avisos em `aula/#`. Ensina os princípios "comando ≠ confirmação" e "antivírus no meio da conexão TLS". |
| `Tópicos da plataforma educacional.txt` | Cronograma | Contrato de tópicos e requisitos de cada aula |

**Lições dos manuais que viram requisitos do projeto**
- **A placa entra por último.** Broker, credenciais, ACL e painel são provados antes, no PC, com Python, MQTT Explorer e Node-RED.
- **O alarme local não pode depender da rede.** O manual da VPS (§11.3) critica laços de reconexão que bloqueiam o programa ("aceitável para o LED, não para a boia"). Nosso firmware reconecta sem bloquear, numa tarefa separada.
- **Segredos ficam fora do código:** `config.h`, fora do git. O `config.example.h` vai no repositório.
- **Antivírus pode interceptar o TLS no PC.** Afeta o Node-RED e o MQTT Explorer, nunca o ESP32 (manual Node-RED §3.4).
- **Tamanho de mensagem:** o broker recusa cargas acima de 1024 B **em silêncio**. O cliente PubSubClient precisa de buffer ≥ 5 + 2 + tópico + carga.
- **LWT:** o broker detecta a queda silenciosa em 1,5 × keepalive (15 s → 22,5 s).

---

## 2. Decisões de projeto (registradas para o relatório)

| Tema | Decisão | Motivo |
|---|---|---|
| Broker principal | Broker da disciplina (OCI), TLS 8883, credenciais da equipe | Pedido no Projeto 2 |
| Broker plano B | Mosquitto no PC com **credenciais próprias no padrão da turma** (perfil `local`: TLS 8883, CA própria, usuários por papel, ACL) | A demonstração não pode cair por falta de internet ou de broker. Desenvolvimento sem depender do professor. |
| Credenciais trocáveis | **Perfis** em `D:\iot\segredos\perfis\<nome>\` (`perfil.json` + `ca.crt`); o ativo fica em `perfil-ativo.txt` (`broker_local\usar_perfil.ps1`) | Trocar `local` ↔ `turma` sem mexer no código. Os tópicos também ficam no perfil, caso a ACL da turma use outro ramo. |
| VPS própria | **Opcional** (exige cartão de crédito na Oracle) | Só se o broker da turma falhar ou como estudo extra |
| Placa | **ESP32 DevKit V1** (ESP32-WROOM-32, dois núcleos Xtensa LX6, 240 MHz, 520 KB de SRAM) | Escolha da equipe em 21/11, no lugar do ESP32-S3 previsto antes. Mesmo core Arduino; muda o mapa de pinos (seção 4.2). |
| Firmware | Arduino IDE (core esp32 3.3.x), PubSubClient 2.8, ArduinoJson 7, Wire puro para o MPU6050 | É o que o professor usa; ler os registradores diretamente rende boas perguntas na banca |
| Arquitetura | FreeRTOS: sensor e alarme no núcleo 1, MQTT no núcleo 0 | Pedido no Projeto 2. O handshake TLS bloqueia ~1–2 s e não pode atrasar a detecção. |
| Dashboard | **Node-RED Dashboard 2.0** (`@flowfuse/node-red-dashboard`) | O pacote antigo `node-red-dashboard` está descontinuado; o manual da VPS (§10.4) usa o 2.0. *Confirmar com o professor.* |
| Servidor usado (27/11) | **Servidor do laboratório** (`6-servidor-no-laboratorio.pdf`): Mosquitto **2.0.22** em `D:\iot\ferramentas\mosquitto-2.0.22`, config em `D:\iot\servidor-lab` (cópia sem senhas em `servidor_lab\`): 1883 sem TLS (placa e Node-RED) + 9001 WebSocket com `http_dir C:\mqtt-web` (o próprio Mosquitto entrega a página); `allow_anonymous false`, 3 usuários (`pagina`, `esp32`, `painel`), ACL por papel | Decisão da Júlia em 27/11. A série 2.1 removeu o `http_dir` (o PDF avisa), por isso a 2.0.22 separada; a 2.1.4 fica para o broker TLS 8883, citado no relatório. **Sem TLS na 1883:** a senha trafega aberta (aceitável só na rede local — ponto do relatório). O sketch do professor usa **1884** no SERVIDOR 2 e o PDF diz 1883: *confirmar com o professor (Etapa 5).* |
| Rede e IP variáveis | Firmware `MODO_LAB`: várias redes (`WiFiMulti`, lista no `wifi.json`); broker procurado em ordem: **NVS** (comando `broker <ip>`) → **mDNS** do notebook (`<COMPUTERNAME>.local`) → IP do `config.h` | O IP do notebook muda de rede para rede; sem certificado, trocar de IP não exige regravar. A página usa o endereço de onde foi aberta. |
| Notificação | **Página `alarme.html`** (som + notificação do navegador) e painel do Node-RED. *Telegram removido em 27/11.* | Decisão da Júlia em 27/11: seguir o material do servidor do laboratório |
| Relatório e slides | LaTeX: relatórios no **formato da revista HardwareX** (classe `elsarticle`, modelo em `docs/relatorio/modelo_hardwarex.tex`); slides em `beamer` | Pedido em 27/11: os relatórios seguem o modelo de artigo da HardwareX (Elsevier, versão 2 de 06/2021, doi:10.5281/zenodo.5078227). Compilar com `docs\relatorio\compilar.ps1` (MiKTeX deste PC). |
| Pasta de segredos | `D:\iot\segredos\` (fora do projeto e do OneDrive) | Adaptação do `C:\iot\segredos` dos manuais, porque o C: está cheio |

---

## 3. Contrato de tópicos (a confirmar com a ACL do broker da turma)

> ⚠️ O cronograma usa `sensor/<equipe>/...`, mas o fluxo de teste do broker da turma usa
> `alunos/alunoXX/...`. **Pergunte ao professor qual ramo a ACL da equipe permite.**
> No firmware, o prefixo fica no `config.h` para trocar em um só lugar.

| Tópico | Quem publica | Carga | Retido | QoS |
|---|---|---|---|---|
| `sensor/<eq>/accel/xyz` | ESP32 | `{"ax":0.01,"ay":-0.02,"az":0.99,"mag":1.00,"ts":1764000000123}` (g, ms) | não | 0 |
| `sensor/<eq>/alarme` | ESP32 | `{"estado":"ALARME"\|"NORMAL","mag":3.4,"limiar":2.5,"ts":...}` | sim | 1* |
| `sensor/<eq>/status` | ESP32 / broker (LWT) | `online` / `offline` | sim | 1* |
| `config/<eq>/threshold` | Node-RED (slider) | `2.5` (g) | **sim** (a placa recebe ao reconectar) | 0/1 |
| `sensor/<eq>/threshold/ack` *(extra)* | ESP32 | limiar efetivamente aplicado | sim | 0 |

\* A PubSubClient publica só em QoS 0. O QoS 1 vale apenas para o LWT e para as assinaturas.
O manual chama a atenção para isso: "comandar não é confirmar". O `ack` mostra no painel
o limiar que a placa **aplicou**, não só o que foi pedido.

**Taxa de publicação:** sensor amostrado a 100 Hz, `accel/xyz` publicado a 10 Hz (máximo 20 Hz), com carga de ~80 B.
O alarme é publicado só na mudança de estado.

---

## 4. Hardware

### 4.1 Lista de compras
- [x] **ESP32 DevKit V1** (módulo ESP32-WROOM-32, 30 pinos) + **cabo USB de dados** *(trocado em 21/11: antes o plano previa o ESP32-S3)*
- [ ] GY-521 (MPU6050) — de preferência 2 unidades (reserva)
- [ ] Buzzer **ativo** 3,3–5 V (se vier passivo, usar `tone()`/LEDC)
- [ ] LED vermelho 5 mm + resistor 220–330 Ω
- [ ] LED verde + resistor *(opcional: "sistema armado / online")*
- [ ] Transistor NPN BC547/2N2222 + resistor 1 kΩ na base (para o buzzer)
- [ ] Protoboard 830 pontos + jumpers macho-macho e macho-fêmea
- [ ] *(opcional)* botão para silenciar/rearmar o alarme
- [ ] *(opcional)* caixinha ou base para fixar o sensor na demonstração

### 4.2 Mapa de pinos (proposta)
| Sinal | GPIO ESP32 DevKit V1 | Observação |
|---|---|---|
| I2C SDA (GY-521) | 21 | padrão do `Wire` no ESP32 clássico |
| I2C SCL (GY-521) | 22 | idem |
| MPU INT *(opcional)* | 19 | interrupção de movimento, extensão |
| LED vermelho | **4** (D4) | via 220–330 Ω até o GND *(27/11: era 26; trocado para a montagem da equipe)* |
| LED verde *(opc.)* | 27 | via 220 Ω — aceso = sistema armado. *(27/11: **não** usar o D35: GPIO 34–39 só servem de entrada)* |
| Buzzer | **5** (D5) | **módulo de buzzer que aciona com 0**: sinal no D5; tom de 2,7 kHz por PWM com saída invertida (`BUZZER_PASSIVO 1` + `BUZZER_LIGA_EM_0 1`), em repouso o D5 fica em 1 *(27/11: era 25, ativo, com transistor NPN; depois "passivo direto", que deixava o módulo apitando fora do alarme)* |
| Botão *(opc.)* | 33 | `INPUT_PULLUP` (tem pull-up interno) |
| LED azul da placa | 2 | já vem soldado; usar como "Wi-Fi/MQTT conectado" |
| GY-521 VCC / GND | 3V3 / GND | o GY-521 tem regulador, aceita 3,3 V |

> Evitar:
> - **GPIO 6–11:** ligados à memória flash; usar trava a placa.
> - **GPIO 34–39:** só entrada, sem pull-up.
> - **Pinos de *strapping* 0, 2, 5, 12 e 15** como entrada: o nível deles na partida muda o modo de boot. O **12** em nível alto pode até impedir a gravação.
> - **GPIO 1/3:** TX/RX do Monitor Serial.
>
> A placa usa um conversor USB-serial (CP2102 ou CH340, veja o chip perto do conector USB). Se o Windows não criar a porta COM, é preciso instalar o driver desse chip. Para gravar, algumas placas exigem segurar o botão **BOOT** quando aparece `Connecting...`.

---

## 5. Organização das pastas

```
D:\Projeto sistemas microprocessados\
├── PLANEJAMENTO.md            ← este arquivo
├── INSTALACOES.md             ← o que foi instalado (para desinstalar depois)
├── .gitignore                 ← config.h, *.csv, flows_cred.json, .venv, build/
├── (pastas do professor)      ← não editar; copiar o que for usar
├── firmware/alarme_iot/       ← alarme_iot.ino, config.example.h, deteccao.h, mpu6050.h
├── broker_local/              ← criar/iniciar/testar o broker com credenciais próprias; trocar perfil
├── testes/ambiente/           ← REGISTRO_TESTES.md + testar_acl.ps1 (Fase 0)
├── testes/deteccao/           ← teste da lógica de detecção no PC, com dados sintéticos
├── simulador/                 ← sim_mpu.py (publica dados falsos e impactos no broker)
├── wokwi/                     ← diagram.json, wokwi.toml (simulação do circuito)
├── nodered/                   ← fluxo_alarme.json (exportado SEM credenciais)
└── docs/
    ├── relatorio/             ← relatório LaTeX
    ├── apresentacao/          ← slides Beamer
    ├── figuras/               ← diagramas, prints, gráficos de dados reais
    └── dados/                 ← CSVs das medições (calibração, latência, robustez)

D:\iot\segredos\               ← perfis\local, perfis\turma, perfil-ativo.txt, token do bot (NUNCA no git)
D:\iot\ferramentas\            ← programas instalados para o projeto (ver INSTALACOES.md)
```

---

## 6. Fases e tarefas

### Fase 0 — Preparação (sáb 21/11 → ter 24/11)

**Compras e informações**
- [x] Pedir os componentes da seção 4.1 — comprados em 21/11, **entrega prevista na sex 27/11**
- [ ] Definir a equipe e o nome `<equipe>` usado nos tópicos *(provisório: `eq01`; para trocar: `criar_broker_local.ps1 -SoAcl -Equipe NOME`)*
- [x] **Credenciais próprias no padrão do professor** (perfil `local`): CA + certificado do servidor, 5 usuários por papel, ACL e `mosquitto.conf`, criados por `broker_local\criar_broker_local.ps1` — **Evidência:** T-01 `[SUCESSO]` e T-02 com 12/12 casos (`testes\ambiente\REGISTRO_TESTES.md`)
- [ ] *(quando vierem)* Credenciais da turma → perfil `turma` (modelo em `broker_local\perfil.exemplo.json`) e testes U-01 a U-03 do registro. **Decisão de 21/11: não pedir ao professor agora; seguir com o perfil próprio.**
- [ ] Perguntar: Dashboard 1 (`/ui`) ou 2.0 (`/dashboard`)? Telegram ou e-mail? Prazo e formato do relatório?
- [x] Guardar as credenciais em `D:\iot\segredos\` (nunca no projeto) — `perfis\local\`, fora do git

**Ambiente no PC** (tudo instalado em `D:\iot\ferramentas`, registrado em `INSTALACOES.md`)
- [x] Mosquitto 2.1.4 (broker + `mosquitto_pub`/`mosquitto_sub`) em `D:\iot\ferramentas\mosquitto`; serviço em início Manual
- [x] MQTT Explorer 0.3.5 (versão portátil)
- [x] Node-RED 5.0.10 (local, `--userDir` no D:) + Dashboard 2.0 + nó do Telegram — iniciar com `D:\iot\ferramentas\node-red\iniciar-node-red.cmd`
- [x] Ambiente Python (venv no D:) + `paho-mqtt` 2.2.0
- [x] Bibliotecas Arduino: PubSubClient 2.8, ArduinoJson 7.4.3 (sketchbook movido para o D:)
- [x] Toolchain conferida: sketch do professor compila (em 21/11 testado para ESP32-S3: 68% flash, 14% RAM; refeito para o DevKit V1 em 21/11, ver Fase 1)
- [ ] *(opcional)* Atualizar o core esp32 de 3.3.10 para 3.3.12 (versão conferida nos manuais)
- [x] `git init` no projeto + `.gitignore` *(antes do primeiro `config.h`)* — branch `main`; o material do professor não é versionado

**Recuperar o Projeto 1 (só PC, sem placa)** — manual MQTT no Windows
- [x] Caps. 3–5: serviço, Janelas R e E (roteiro guiado em `testes\ambiente\REGISTRO_TESTES.md`, P1-01 a P1-09) — **Evidência:** `teste Ola, MQTT!` na Janela R (21/11)
- [x] Caps. 8–11: envio por linha, laço, curingas, retenção (P1-10 a P1-19)
- [x] Cap. 14: atividades A–D e as 7 questões (respostas no registro; material de estudo em `docs\estudo\conceitos_mqtt.pdf`)
- [x] §13.2, parte do PC: broker aberto à rede local — **Evidência:** `TcpTestSucceeded : True` em `192.168.1.7` e `teste pela rede` recebido (P1-20 a P1-26)
- [ ] §13.2, parte da placa *(Fase 3)*: rede Wi-Fi para *Private* (hoje `Public`) + regra de firewall `Mosquitto 1883 (aula)` → registrar no `INSTALACOES.md` seção C

**Provar o broker da turma sem placa** (escada E0–E8 adaptada)
- [x] `teste_sem_instalar.py localhost --sem-tls --anonimo` — **Evidência:** `[SUCESSO]` (21/11, broker de teste na porta 18830)
- [ ] `teste_sem_instalar.py <broker> --porta 8883 --ca ca.crt --usuario <eq>` — **Evidência:** cinco etapas OK
- [x] MQTT Explorer conectado com TLS e validação ligada — **Evidência:** árvore do ramo da equipe visível (perfil `local`: S-06 em 21/11; repetir no perfil `turma` quando houver)
- [ ] Se o TLS falhar só no PC: conferir a interceptação pelo antivírus (manual Node-RED §3.4)
- [x] ACL provada no perfil `local` (permitido chega, proibido some, `Denied PUBLISH` no log) — T-02
- [ ] Publicar e assinar em `sensor/<eq>/teste` no broker da turma — **Evidência:** mensagem vista no Explorer (prova a ACL da turma)

### Fase 1 — Firmware v1, sem hardware (dom 22/11 → qui 26/11)

**Lógica testável no PC**
- [x] `deteccao.h` em C++ puro (sem Arduino): máquina de estados `NORMAL → SUSPEITA → ALARME → ESPERA → NORMAL` *(21/11; + duração mínima do alarme 3 s e histerese limitada para limiares baixos)*
  - dispara: `mag > limiar` por **N** amostras consecutivas (ex.: N = 3 a 100 Hz = 30 ms)
  - desarma: `mag < limiar − H` por **M** amostras (histerese H ≈ 0,3 g)
  - tempo de espera ≈ 5 s, sem novo alarme
- [x] Teste no PC com sinais sintéticos: repouso, ruído, pico curto (não dispara), impacto real (dispara), vibração perto do limiar (não oscila) — **Evidência:** 22/22 em `testes\deteccao\RESULTADOS.md`; CSVs para os gráficos em `docs\dados\`
- [x] Filtro: média móvel exponencial (EMA) nos eixos, com `α` configurável; justificar a escolha da frequência de corte no relatório (α = 0,5 → f<sub>c</sub> ≈ 11,5 Hz a 100 Hz; teste D12)

**Firmware**
- [x] `config.example.h` (padrão do professor): Wi-Fi, broker, porta, usuário, senha, `CA_CERT`, prefixo `<eq>`; perfis **TURMA (TLS 8883)** e **LOCAL (1883)** escolhidos por `#define`
- [x] Driver MPU6050 por `Wire`: acordar (`PWR_MGMT_1`), escala ±8 g (`ACCEL_CONFIG`), filtro DLPF (`CONFIG`), leitura em rajada de 6 bytes, conferência do `WHO_AM_I` (0x68)
- [x] Calibração de offset na partida (média de ~200 amostras em repouso)
- [x] `tarefaSensor` (núcleo 1, 100 Hz, `vTaskDelayUntil`) → fila para o alarme e para o MQTT
- [x] `tarefaAlarme` (núcleo 1): roda a `deteccao.h`, aciona LED e buzzer e **funciona sem rede**
- [x] `tarefaMqtt` (núcleo 0):
  - `WiFiClientSecure` + `setCACert`; reconexão sem bloquear, espaçada (backoff)
  - LWT `status=offline` retido; `keepalive` de 15 s; `setBufferSize(512)`
  - publica `accel/xyz` a 10 Hz e `alarme` na mudança de estado
  - assina `config/<eq>/threshold` e valida o valor (faixa 1,2–8 g, rejeita texto inválido)
- [x] Limiar passado por **fila** (`filaLimiar`, `xQueueOverwrite`) em vez de mutex: só a `tarefaAlarme` mexe no detector. Salvo na NVS (`Preferences`, só grava se mudou) e sobrevive ao reset
- [x] Horário NTP (`configTime`) para `ts`; usa `millis()` se ainda não sincronizou
- [x] Fila de alarmes pendentes: um alarme ocorrido **sem rede** é publicado quando a rede volta
- [x] Comandos pelo Monitor Serial para depurar (`estado`, `limiar X`, `teste`), no estilo do sketch do professor
- [x] **Evidência:** compila sem avisos nos arquivos do projeto para "DOIT ESP32 DEVKIT V1" (`firmware\compilar.ps1`, 21/11): **TLS 80% flash / 14% RAM**; **Wokwi 74% / 14%**. *Flash apertada: se crescer, trocar o esquema de partição (ex.: "Minimal SPIFFS").*
- [x] `config.h` **gerado** do perfil ativo por `broker_local\gerar_config.ps1` (Wi-Fi em `D:\iot\segredos\wifi.json`); `-Wokwi` gera a versão sem senhas

**Simulação**
- [x] Projeto Wokwi (`wokwi.com`, no navegador, sem instalar): ESP32 DevKit V1 (a placa padrão do Wokwi) + MPU6050 + LED + buzzer — arquivos prontos com `wokwi\preparar_wokwi.ps1` (circuito em `wokwi\diagram.json`)
- [x] No Wokwi, usar o perfil **público** (`broker.hivemq.com:1883`, prefixo único aleatório em `D:\iot\segredos\wokwi-prefixo.txt`) — **sem nenhuma senha** (conferido no `config.h` gerado)
- [x] **Evidência:** ao mover o slider do MPU no Wokwi, o alarme dispara, o LED acende e a mensagem aparece no MQTT Explorer (W-01 a W-12 em `testes\firmware\REGISTRO_WOKWI.md`)

### Fase 2 — Node-RED e notificação, sem hardware (qua 25/11 → seg 30/11)

- [x] `sim_mpu.py`: publica `accel/xyz` a 10 Hz com ruído, injeta impactos (tecla ou intervalo aleatório), publica `alarme` e assina `threshold` (imita o ESP32) — usa a `deteccao.h` do firmware via DLL; SIM-01 a SIM-07 em `testes\simulador\REGISTRO_SIMULADOR.md` (21/11)
- [x] Fluxo base (manual Node-RED caps. 3–6): nó broker com TLS + `ca.crt` + "Verify server certificate" — **Evidência:** `Connected to broker: nodered-eq01-d9c4@mqtts://127.0.0.1:8883`; no broker, `u'painel'` (21/11). Credenciais e tópicos por `${VARIÁVEL}` do perfil ativo (`nodered\iniciar_node_red.ps1`); fluxo gerado por `nodered\montar_fluxo.py`
- [x] Editor restrito a `uiHost: "127.0.0.1"` (manual VPS §10.1) — log: `Server now running at http://127.0.0.1:1880/`
- [x] Dashboard:
  - [x] gráfico de Ax, Ay e Az (janela de 30–60 s)
  - [x] medidor (gauge) da magnitude, com faixa colorida e o limiar marcado
  - [x] indicador de alarme verde/vermelho
  - [x] indicador online/offline da placa (LWT)
  - [x] tabela de **histórico de eventos com data e hora** (guardada em contexto persistente ou arquivo) — `context\aba_alarme\flow.json`
  - [x] **slider do limiar** → `config/<eq>/threshold` retido + texto "limiar aplicado" (do `ack`) — P-01 a P-07 em `testes\nodered\REGISTRO_PAINEL.md`
  - [x] *(extra)* latência fim a fim estimada (`agora − ts`)
- [x] ~~Telegram~~ — **removido do projeto em 27/11** (os nós saíram do fluxo; avisos pela página `alarme.html` e pelo painel). Histórico do que foi feito antes:
- [x] Telegram: criar o bot (BotFather), guardar o token em `D:\iot\segredos`, instalar `node-red-contrib-telegrambot` — `@alarme_ufabc_bot`; `telegram.json` preenchido por `nodered\configurar_telegram.ps1`
  - [x] mensagem: "⚠️ Impacto detectado: 3,4 g às 21:07:12 (limiar 2,5 g)" — TG-02 (chegou no celular)
  - [x] limitação de taxa (1 mensagem a cada 30 s) + aviso de placa offline/online — offline: TG-03; limite: TG-04 (suprimidos são citados no aviso seguinte)
- [ ] *(opcional)* e-mail via `node-red-node-email`
- [x] Exportar o fluxo **sem credenciais** para `nodered/fluxo_alarme.json` e revisar se há segredos em nós `function` — o próprio arquivo do fluxo é o do projeto; credenciais só como `${...}` (TG-05)
- [x] **Evidência:** com o `sim_mpu.py`, o impacto aparece no gráfico, o indicador fica vermelho, a linha entra no histórico e o Telegram chega (P-04 + TG-02, 21/11)

### Lab 25/11 (Projeto 3) — usar a bancada do laboratório
- [x] Preparação (21/11): roteiro `testes\lab\ROTEIRO_LAB_25-11.md`; comando `csv` no firmware + `testes\lab\capturar_csv.py` (testado com placa falsa); `broker_local\preparar_rede.ps1` (certificado com o IP do hotspot, broker em 0.0.0.0, `config.h`); plano B `gerar_config.ps1 -Publico`. **Achado:** o firewall do notebook é o do **Kaspersky** (regras do Windows inativas): liberar nele no ensaio de terça. **Ensaio feito em 22/11:** hotspot `FOGUETE2.0` (2,4 GHz), notebook em `192.168.155.62`, rede Privada + Kaspersky (rede Confiável, `mosquitto.exe` liberado); o celular alcançou a porta 8883 (log do broker); `wifi.json` criado, `config.h` regerado e firmware compilado (80% / 14%). *(Correção 27/11: esse ensaio foi feito por **outro grupo** — hotspot `FOGUETE2.0`, notebook com Kaspersky —, não neste PC nem por esta equipe. Aqui, a rede é a `SisMic` e o servidor do lab, ver Fase 3.)*
- [ ] Gravar na ESP32 + GY-521 da bancada; testar sensor → alarme local → MQTT
- [ ] Coletar dados reais: repouso (5 min), batidas leves, médias e fortes (CSV pelo Serial) — servem para calibrar
- [ ] Anotar no diário o que funcionou e o que não funcionou

### Fase 3 — Hardware próprio (chega na sex 27/11 → até 01/12)
- [ ] Montar na protoboard conforme a seção 4.2; foto do circuito para o relatório
- [ ] Esquema elétrico (circuitikz/TikZ ou Fritzing → PDF)
- [ ] Teste por camadas: (1) `WHO_AM_I` e leitura crua → (2) magnitude em repouso ≈ 1,00 g → (3) LED/buzzer pelo comando `teste` → (4) Wi-Fi → (5) MQTT TLS → (6) sistema completo
- [ ] Calibração: histograma da magnitude em repouso vs. impacto; escolher limiar, N, H e tempo de espera **com dados**; registrar no relatório
- [ ] **Evidência:** 20 batidas → 20 alarmes; 5 min em repouso e mexendo a mesa de leve → 0 falsos alarmes

### Fase 4 — Robustez e integração (lab 02/12 + casa)
Registrar **cada teste em tabela** (o que foi feito, o que se esperava, o que aconteceu, tempo medido):
- [ ] Wi-Fi cai (desligar o hotspot): o alarme local continua; reconecta sozinho; alarmes pendentes são publicados — tempo de reconexão
- [ ] Broker inacessível: idem; o `status` vira `offline` no painel em ≤ 22,5 s (1,5 × keepalive)
- [ ] Placa resetada: o limiar volta pela NVS e pela mensagem retida; o painel mostra `online`
- [ ] Node-RED reiniciado: o histórico persiste
- [ ] Latência: ida e volta pelo broker (como o `medir` do professor) e `ts` → painel; média, mínimo e máximo
- [ ] Teste longo: 1 h ligado sem travar (heap livre estável — publicar `heap` no `status` ou no Serial)
- [ ] Plano B ensaiado: trocar para o perfil LOCAL (Mosquitto no notebook + hotspot do celular) em < 5 min
- [ ] **Vídeo** (1–3 min): impacto → LED/buzzer → dashboard → Telegram no celular → derrubar o Wi-Fi → recuperação

### Fase 5 — Checkpoint (sex 04/12)
- [ ] 3–5 slides rápidos (podem ser o esqueleto do Beamer final): arquitetura, estado atual, pendências
- [ ] Demonstração curta, mesmo que parcial
- [ ] Anotar **todos** os ajustes pedidos pelo professor → virar tarefas na Fase 6

### Fase 6 — Ajustes e ensaio da demonstração (05/12 → 08/12)
- [ ] Aplicar os ajustes do checkpoint
- [ ] Roteiro da demonstração, seguindo a ordem do checklist de avaliação (seção 7)
- [ ] Ensaiar 2× do zero (bancada desmontada → funcionando), cronometrar
- [ ] Kit da bancada: placa montada, cabo de reserva, GY-521 de reserva, celular com hotspot configurado (2,4 GHz, WPA2), notebook com Mosquitto local pronto, carregadores
- [ ] Preparar respostas para perguntas prováveis (seção 8)

### Fase 7 — Documentação em LaTeX (começa em 28/11, termina 10/12)
**Relatório** (`docs/relatorio/`)
- [x] Modelo no formato HardwareX: `docs/relatorio/modelo_hardwarex.tex` (+ `hardwarex.tex`, `referencias.bib`, `compilar.ps1`). Copiar para `relatorio_parte3.tex` / `relatorio_final.tex`.
- [ ] Estrutura HardwareX (todas as seções obrigatórias): resumo (≤ 200 palavras) e 3–6 palavras-chave · tabela de especificações · hardware em contexto · descrição do hardware (arquitetura, firmware, broker e segurança, Node-RED) · arquivos de projeto · lista de materiais com custos · instruções de montagem (esquema, pinos) · instruções de operação · validação e caracterização (calibração, latência, robustez) · declarações éticas · CRediT · agradecimentos · referências (manuais do professor, datasheet do MPU6050, especificação MQTT 3.1.1)
- [ ] Figuras: diagrama de blocos (TikZ), máquina de estados (TikZ), esquema elétrico, prints do dashboard, gráficos `pgfplots` com dados reais
- [ ] Trechos de código com `listings`/`minted`

**Apresentação** (`docs/apresentacao/`, Beamer)
- [ ] ~12–15 slides: problema → arquitetura → hardware → firmware (FreeRTOS + detecção) → MQTT → dashboard → testes → vídeo/QR code → conclusões
- [ ] Ensaiar com tempo cronometrado

- [ ] Revisão final: nenhum segredo no relatório, nos slides, no repositório ou nos fluxos exportados

### Fase 8 — Encerramento (após 11/12)
- [ ] Entregar os arquivos pedidos (PDFs, código, vídeo)
- [ ] Trocar ou descartar senhas que circularam; restaurar o perfil de rede e as regras de firewall alteradas
- [ ] Desinstalar as ferramentas seguindo `INSTALACOES.md`

---

## 7. Mapa: item de avaliação → onde está provado

| Item do checklist | Implementação | Evidência para mostrar |
|---|---|---|
| Leitura do sensor | Driver `Wire`, ±8 g, 100 Hz, calibração de offset | Serial/gráfico com ≈ 1 g em repouso |
| Filtragem | EMA nos eixos + DLPF do MPU | Gráfico cru vs. filtrado (relatório) |
| Detecção com histerese | Máquina de estados, N/M amostras, H, tempo de espera | Vibração perto do limiar não oscila; tempo de espera visível |
| MQTT | TLS 8883, JSON, retenção, LWT, limiar remoto | MQTT Explorer com a árvore de tópicos |
| Dashboard | Gráficos, gauge, indicador, histórico, slider | Painel ao vivo |
| Notificação | Telegram com limitação de taxa | Celular recebendo durante a demonstração |
| Robustez | Reconexão sem bloqueio, alarme offline, NVS, fila de pendentes | Derrubar o Wi-Fi ao vivo e mostrar a recuperação |

## 8. Perguntas prováveis da banca (preparar respostas)
- Por que o MQTT fica no núcleo 0 e o sensor no núcleo 1? O que aconteceria numa só tarefa durante o handshake TLS?
- Como as tarefas trocam dados (fila/mutex)? Que condição de corrida existe no limiar?
- Por que N amostras consecutivas? Por que histerese **e** tempo de espera — qual problema cada um resolve?
- Por que o limiar é publicado retido? E por que um comando de ação (ex.: "silenciar") **não** deve ser retido?
- Como o painel sabe que a placa caiu? Quanto tempo leva? (LWT, 1,5 × keepalive)
- O que o TLS garante e o que não garante? Para que serve o `ca.crt`?
- Qual o tamanho da mensagem e qual o limite? (PubSubClient e `message_size_limit`)
- QoS 0 vs. 1: o que a PubSubClient suporta para publicar?
- O que acontece se a escala do MPU fosse ±2 g num impacto forte?

## 9. Riscos e planos B

| Risco | Prevenção / plano B |
|---|---|
| Componentes atrasam | Wokwi + simulador Python + bancada do lab em 25/11 e 02/12 |
| Broker da turma fora do ar no dia | Perfil LOCAL: Mosquitto no notebook + hotspot (ensaiado na Fase 4) |
| Rede da universidade isola os dispositivos ou é Enterprise | Hotspot próprio em 2,4 GHz, WPA2 (Guia Casa/Lab §3) |
| Antivírus intercepta o TLS no PC | Exclusão do IP do broker/porta 8883 (manual Node-RED §3.4) |
| Firewall bloqueia o broker local (`mqtt -2`) | Manual de Diagnóstico; perfil de rede Private só em rede confiável |
| GY-521 com defeito | Comprar 2 unidades |
| Falsos alarmes na demonstração | Calibração com dados; limiar ajustável ao vivo pelo slider |
| Vazamento de senha | `config.h` e `.gitignore` desde o início; revisão antes de cada entrega |

## 10. Perguntas abertas para o professor
- [ ] Ramo de tópicos permitido para a equipe (`sensor/<eq>` ou `alunos/alunoXX`)?
- [ ] Host, porta e `ca.crt` do broker da turma; credenciais da equipe
- [ ] Dashboard 1 ou 2.0? Telegram, e-mail ou ambos?
- [ ] Relatório: prazo, tamanho, entrega (PDF? código junto? vídeo onde?)
- [ ] Tamanho da equipe e divisão de tarefas esperada

---

## Diário de bordo
| Data | O que foi feito | Problemas / observações |
|---|---|---|
| 21/11 | Leitura de todo o material do professor; planejamento criado | Sem hardware ainda; componentes a comprar |
| 21/11 | Ferramentas da Fase 0 instaladas em `D:\iot\ferramentas` e testadas (ver `INSTALACOES.md`) | Nos manuais, trocar `C:\Program Files\mosquitto` por `D:\iot\ferramentas\mosquitto`. O teste do professor exige `--sem-tls` para o broker local sem TLS. |
| 21/11 | Componentes comprados (entrega prevista na sex 27/11) | No lab de 25/11 usar a bancada do laboratório |
| 21/11 | `git init` + `.gitignore`; credenciais próprias (perfil `local`, TLS 8883) criadas e validadas (T-01, T-02 com 12/12); registro de testes e roteiro do Projeto 1 em `testes\ambiente\` | Bug corrigido no script: a saída do openssl entrava no valor de retorno da função (PowerShell). A ACL descarta em silêncio: só o log do broker mostra `Denied PUBLISH`. |
| 21/11 | Projeto 1 concluído no PC: P1-01 a P1-26, atividades A–D e as 7 questões; material de estudo `docs/estudo/conceitos_mqtt.pdf` | Rede Wi-Fi está como *Public* e não há regra de firewall: resolver na Fase 3, antes de conectar o ESP32 |
| 21/11 | Repositório privado no GitHub: `FOGUETE-1995/sistemas_microprocessados` (push da branch `main`) | Segredos, material do professor e dados brutos ficam fora pelo `.gitignore` (conferido antes do push). *(Correção 27/11: o `FOGUETE-1995` é de **outro grupo**. O repositório desta equipe é o privado `Bliss-Vital/sistemas_microprocessados`, remote `bliss`, desde 27/11.)* |
| 21/11 | Fase 1 concluída: detecção (22/22 no PC), firmware v1 (compila sem avisos, 80% flash), Wokwi W-01 a W-12, simulador SIM-01 a SIM-07 | Defeito achado no Wokwi e corrigido: estado de alarme retido ficava desatualizado após queda. Placa trocada para ESP32 DevKit V1. |
| 21/11 | Fase 2 concluída: painel Dashboard 2.0 (P-01 a P-07) e Telegram `@alarme_ufabc_bot` (TG-01 a TG-03, TG-05) | Credenciais do Node-RED (MQTT e Telegram) só por variáveis de ambiente lidas de `D:\iot\segredos`; nenhuma senha no fluxo |
| 27/11 | Placa real funcionando (COM7): sensor, alarme local, Wi-Fi SisMic, MQTT TLS e painel. Pinos da equipe: buzzer passivo D5, LED alarme D4, LED armado D27 (o D35 só é entrada) | Repositório novo: `Bliss-Vital/sistemas_microprocessados` (privado). `LYNCON/` fora do git (tem senhas). |
| 27/11 | **Mudança de plano:** Telegram removido; alarme no **servidor do laboratório** (roteiro 6). Mosquitto 2.0.22 extraído (sem serviço), `D:\iot\servidor-lab` (conf, ACL, passwd), `C:\mqtt-web` (`alarme.html` + `mqtt.min.js` 5.10.1), firewall 1883/9001 (Privado/Público, sub-rede local). Firmware `MODO_LAB` (84% flash, 15% RAM) com WiFiMulti, mDNS e comando `broker`; Node-RED em 127.0.0.1:1883 como `painel`. **Testes:** login com senha ok; sem senha e senha errada → `not authorised`; ACL (`esp32` não escreve o limiar → `Denied PUBLISH`); 9001 entrega a página pelo localhost e pelo IP; placa achou o notebook por mDNS (`computadorjúlia.local`, mesmo com acento); comando `teste` → `ALARME 4,29 g` no broker e **página vermelha "IMPACTO!"** (confirmado pela Júlia) | O download do mosquitto.org travava a ~40 KB/s por conexão: baixado em 16 partes em paralelo, SHA-256 igual ao do winget (`2D3D57D9…84BC`). Sem 7-Zip instalado: 7-Zip 24.09 extraído do MSI (`msiexec /a`, hash do winget). **Pendentes da 2C:** queda (offline ≤ 22,5 s), limiar pela página, celular em `http://<ip>:9001/alarme.html`. |
| | | |
