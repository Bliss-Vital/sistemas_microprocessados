# Roteiro do lab de quarta, 25/11 (Projeto 3: alarme, histerese, Telegram)

> **Correção (27/11):** o ensaio de 22/11 registrado aqui (hotspot `FOGUETE2.0`, notebook com
> Kaspersky, IP `192.168.155.62`) foi feito por **outro grupo**, não neste PC nem por esta equipe.
> O texto foi mantido só como referência. Nesta equipe, desde 27/11: rede `SisMic`, Firewall do
> Windows, **servidor do lab** (Mosquitto 2.0.22, 1883 + 9001) e **sem Telegram** — ver `27.md`.

**Montagem:**
- notebook (este, com tudo no D:) + placa **ESP32 DevKit V1** e GY-521 da bancada;
- o notebook e a placa no **hotspot do celular**;
- o broker roda no notebook (perfil `local`, TLS 8883).

> No notebook, **quem controla o firewall é o Kaspersky**: as regras do Firewall do Windows estão inativas. Clientes no próprio notebook (Node-RED, MQTT Explorer) funcionam sempre. Só a placa, que chega **de fora**, pode ser barrada. Por isso existe o ensaio de terça e o plano B.

---

## A. Ensaio em casa (~20 min) — **feito no dom 22/11**

- [x] **Hotspot do celular em 2,4 GHz.** `FOGUETE2.0`: 2,4 GHz, canal 11, WPA2-Personal (conferido com `netsh wlan show interfaces`). O ESP32 não conecta em 5 GHz.
  - **Android:** *Ponto de acesso* → *Banda* → 2,4 GHz.
  - **iPhone:** ative *Maximizar compatibilidade*.
  - Anote o nome e a senha.
- [x] **`D:\iot\segredos\wifi.json`** *(22/11: SSID `FOGUETE2.0`; `config.h` regerado e firmware compilado: 80% flash / 14% RAM)* com a rede do hotspot (Bloco de Notas):
  ```json
  { "ssid": "NOME_DO_HOTSPOT", "senha": "SENHA_DO_HOTSPOT" }
  ```
- [x] **Conectar o notebook ao hotspot** e rodar:
  ```
  & "D:\Projeto sistemas microprocessados\broker_local\preparar_rede.ps1"
  ```
  O script reemite o certificado com o IP do hotspot, abre o broker para a rede, gera o `config.h` e lista o que falta.
- [x] Rodar **como administrador** o comando que ele mostrar para a rede ficar *Privada*:
  `Set-NetConnectionProfile -InterfaceAlias 'Wi-Fi' -NetworkCategory Private`
- [x] **No Kaspersky:** *Configurações → Proteção → Firewall*. *(22/11: `FOGUETE2.0` como **Confiável** + `mosquitto.exe` liberado; `INSTALACOES.md` C5–C6)*
  - Em **Redes**, marque a rede do hotspot como **Rede local** (ou *Confiável*).
  - Se houver *Regras de aplicativos*, permita o `D:\iot\ferramentas\mosquitto\mosquitto.exe` a **receber conexões**.
  - Os nomes dos menus mudam um pouco entre versões.
- [x] **Teste sem placa.** Suba o broker (`broker_local\iniciar_broker_local.ps1`) e, do **celular** (ele é o roteador do hotspot), abra no navegador `https://IP_DO_NOTEBOOK:8883`:
  - **erro de certificado ou "conexão recusada/encerrada" na hora** → a porta está **aberta**;
  - **fica carregando até "tempo esgotado"** → a porta está **bloqueada**: revise o Kaspersky.
- [x] Anotar o IP do notebook no hotspot: **`192.168.155.62`** (celular/gateway: `192.168.155.35`; costuma se repetir na mesma rede).
  - **Resultado (22/11):** do notebook, MQTT com TLS e validação pelo IP do hotspot: publicou e recebeu. Do celular, `https://192.168.155.62:8883` deu **`ERR_EMPTY_RESPONSE` na hora** → porta **aberta**; no log do broker: `New connection from 192.168.155.35`, `certificate unknown` (esperado no navegador) e `First packet not CONNECT`.
- [x] Registrar no `INSTALACOES.md`, seção C, o que mudou: o perfil da rede e as regras do Kaspersky.
- [ ] Carregar o notebook e o celular e separar o cabo USB de dados (ver seção B).

---

## A2. Ensaio opcional em casa: Wokwi + painel + Telegram (~15 min, sem placa)

Guia completo, com a verificação da conexão e os problemas comuns: `docs/guia_teste_wokwi.pdf` (aqui está o resumo; WP-08 a WP-10 só estão no guia).

O perfil `wokwi` (`D:\iot\segredos\perfis\wokwi`) liga o Node-RED ao **mesmo broker público** do Wokwi (`broker.hivemq.com`, com TLS na porta 8883). O perfil ativo continua sendo o `local`. **Não** é preciso subir o broker local para este teste.

1. [ ] **Painel:** num terminal:
   ```
   cd "D:\Projeto sistemas microprocessados"
   .\nodered\iniciar_node_red.ps1 -Perfil wokwi
   ```
   Espere `Connected to broker: ...@mqtts://broker.hivemq.com:8883` (~20 s). Abra **http://127.0.0.1:1880/dashboard**.
2. [ ] **Telegram:** em outro terminal:
   ```
   cd "D:\Projeto sistemas microprocessados"
   .\nodered\configurar_telegram.ps1 -SoTeste
   ```
   A mensagem de teste chega no celular.
3. [ ] **Wokwi:** abra o projeto salvo (arquivos em `wokwi\projeto`) e clique em ▶. Espere `[mqtt] conectado` no Serial. Deixe a aba **visível**: pausada ou em segundo plano por mais de ~22 s, a placa cai (LWT).
   - Se você rodar o `preparar_wokwi.ps1`, rode depois `.\broker_local\gerar_config.ps1`; senão o `config.h` do firmware fica no modo Wokwi.

| # | Fazer | Esperado | Obtido | OK |
|---|---|---|---|---|
| WP-01 | ▶ no Wokwi | painel "Placa ONLINE"; gráfico se mexendo | | [ ] |
| WP-02 | mover os controles do MPU6050 | Ax, Ay, Az e o medidor acompanham | | [ ] |
| WP-03 | Serial do Wokwi: `teste` + Enter | cartão vermelho ~3 s, linha no histórico, "⚠️ Impacto detectado" no Telegram | | [ ] |
| WP-04 | slider do painel em 4,0 | "⏳ pedido…" → "✔ placa aplicou 4,00 g"; no Serial `limiar 4.00 g aplicado` | | [ ] |
| WP-05 | voltar o slider para 2,5 | "✔ placa aplicou 2,50 g" | | [ ] |
| WP-06 | esperar 30 s desde o WP-03; `teste`; esperar `rearmado`; `teste` de novo (menos de 30 s depois) | 2 alarmes no painel, **1** aviso no Telegram | | [ ] |
| WP-07 | esperar 30 s e `teste` | aviso com "(+1 impacto(s)…)" | | [ ] |
| WP-11 | parar a simulação (■) | em até ~22 s: painel OFFLINE e "📴 Placa OFFLINE" no Telegram | | [ ] |

No fim: `Ctrl+C` no Node-RED e **Wokwi parado**. O histórico do painel guarda estes eventos (é o mesmo arquivo do perfil `local`).

---

## B. Antes de sair de casa (quarta de manhã)

- [ ] Notebook e celular **carregados**; carregador do notebook na mochila.
- [ ] **Cabo USB de dados** (um que já tenha transferido arquivos; cabo só de carga não grava a placa).
- [ ] Este roteiro aberto no notebook ou no celular.
- [ ] Simulação do Wokwi **parada** (no plano B, ela usaria os mesmos tópicos da placa).

---

## C. Na bancada, passo a passo

> Em todo comando abaixo: abra o **Terminal** do Windows (PowerShell) e cole as linhas. Cada janela de terminal fica aberta até o fim do lab.

### C1. Celular e notebook na rede (~3 min)

1. [ ] No celular: **dados móveis LIGADOS** (o hotspot passa a internet adiante: o Telegram do Node-RED e o relógio NTP da placa precisam dela).
2. [ ] Ligar o **ponto de acesso `FOGUETE2.0`** (já está em 2,4 GHz). Se o Android tiver *"Desligar automaticamente quando ninguém estiver conectado"*, desative.
3. [ ] No notebook: ícone de Wi-Fi → **`FOGUETE2.0`** → Conectar.
4. [ ] **Janela 1** (fica para o broker):
   ```
   cd "D:\Projeto sistemas microprocessados"
   .\broker_local\preparar_rede.ps1
   ```
   Leia a primeira linha: `Rede: FOGUETE2.0 ... | IP do notebook: ... | tipo: Private`.
   - **IP = `192.168.155.62`** (o do ensaio): nada mudou.
   - **IP diferente:** tudo bem, o script já refez o certificado e o `config.h` com o IP novo. Siga em frente: a gravação do passo 11 leva o IP novo para a placa.
   - **`tipo: Public`:** rode, num terminal **como administrador**: `Set-NetConnectionProfile -InterfaceAlias 'Wi-Fi' -NetworkCategory Private`
   - O aviso *"Firewall do Windows INATIVO ... Kaspersky"* e a sugestão `New-NetFirewallRule` são **normais**: o Kaspersky já foi liberado no ensaio (rede Confiável + `mosquitto.exe`).

### C2. Broker (~1 min) — Janela 1

5. [ ] Na mesma Janela 1:
   ```
   .\broker_local\iniciar_broker_local.ps1
   ```
   Esperado: `Opening ipv4 listen socket on port 8883` e nenhuma linha de erro. **Deixe a janela aberta**: é aqui que aparece a placa conectando.
   - Se o Kaspersky perguntar sobre o `mosquitto.exe`: **Permitir**.

### C3. Painel (~1 min) — Janela 2

6. [ ] Abra outra janela do Terminal:
   ```
   cd "D:\Projeto sistemas microprocessados"
   .\nodered\iniciar_node_red.ps1
   ```
   Esperado: `Server now running at http://127.0.0.1:1880/` e `Connected to broker`.
7. [ ] No navegador: **http://127.0.0.1:1880/dashboard** → "Placa OFFLINE" (normal: a placa ainda não foi gravada).
   - **Confira o Telegram antes da placa.** Em outro terminal, na pasta do projeto: `.\nodered\configurar_telegram.ps1 -SoTeste` → a mensagem de teste tem que chegar no celular. Não chegou: confira os dados móveis.

### C4. Montagem e gravação da placa (~10 min) — Janela 3

8. [ ] **Confira a placa da bancada:** deve ser um **ESP32 DevKit** com o módulo metálico escrito **ESP32-WROOM-32** (30 ou 38 pinos, um só conector USB). Se for **ESP32-S3** ou **C3** (está escrito no módulo; a S3 costuma ter dois USB), **pare aqui**: o firmware é para o WROOM-32, e a S3 nem tem GPIO 22. Faça a coleta com a placa de um colega ou peça ajuda para adaptar.
9. [ ] **Ligações** (com a placa **fora** do USB):

   | GY-521 / peça | Pino do ESP32 DevKit V1 |
   |---|---|
   | VCC / GND | **3V3** / GND |
   | SDA / SCL | **GPIO 21 / GPIO 22** (escritos `D21` / `D22` na placa) |
   | LED vermelho (+ 220 Ω para o GND) | GPIO 26 |
   | LED verde (+ 220 Ω) *(opcional)* | GPIO 27 |
   | Buzzer | GPIO 25 (via transistor NPN, se houver; um buzzer pequeno de módulo pode ir direto) |
   | Botão *(opcional)* | GPIO 33 e GND |

   O mínimo para o lab é **só o GY-521** (4 fios). LED e buzzer entram se a bancada tiver.
10. [ ] Placa no USB. **Janela 3**:
    ```
    D:\iot\ferramentas\venv\Scripts\python.exe "D:\Projeto sistemas microprocessados\testes\lab\capturar_csv.py" --listar
    ```
    Anote a porta marcada `<- provavelmente a placa` (CP210x ou CH340): **COM____**
    - **Nenhuma porta:** troque o cabo. Se continuar, falta o driver do chip USB (o Windows Update costuma instalar sozinho em 1 a 2 min; tire e ponha o cabo).
11. [ ] Gravar (troque `COM5` pela sua porta; leva ~2 min):
    ```
    cd "D:\Projeto sistemas microprocessados"
    .\firmware\compilar.ps1 -Porta COM5
    ```
    Esperado no fim: `Hard resetting via RTS pin...`
    - **Travou em `Connecting.....`:** segure o botão **BOOT** da placa até aparecer `Writing at ...`, depois solte.
    - **`could not open port` / `Access denied`:** outro programa está com a porta (Monitor Serial aberto?). Feche e grave de novo.

    **Alternativa: gravar pela Arduino IDE** (mesmo resultado; dispensa os passos 10 e 11 no terminal):
    1. O `preparar_rede.ps1` (passo 4) já tem que ter rodado **antes** de abrir o sketch: é ele que escreve o `config.h` com o IP do dia. Se o IP mudar com a IDE aberta, feche e reabra o sketch.
    2. *File → Open* → `D:\Projeto sistemas microprocessados\firmware\alarme_iot\alarme_iot.ino` (confira a aba `config.h` no topo).
    3. *Tools → Board → esp32 →* **DOIT ESP32 DEVKIT V1**; o resto do menu *Tools* no padrão.
    4. *Tools → Port →* a COM da placa (CP210x/CH340) → botão **Upload** (→). Travou em `Connecting...`: segure **BOOT**.
    5. O Monitor Serial da própria IDE não precisa ser fechado para gravar (ela solta a porta sozinha). **Só** precisa fechar para a coleta de CSV (seção E).

### C5. Monitor Serial (~2 min)

12. [ ] Abra a **Arduino IDE** → *Tools* → *Port* → a sua COM → ícone da lupa (**Serial Monitor**), no canto superior direito.
13. [ ] Na barra do Monitor: **115200 baud** e fim de linha **"New Line"** (ou "Both NL & CR"). *Com "No Line Ending" os comandos são ignorados.*
14. [ ] Com a placa **parada e deitada**, aperte o botão **EN** (reset) para ver a partida desde o começo. Siga a tabela D.

> **Uma porta, um programa:** para **gravar** (passo 11) ou **capturar CSV** (seção E), feche antes o Monitor Serial.

---

## D. Testes (registrar o que aparecer)

| # | Teste | Como fazer | Esperado | Obtido | OK |
|---|---|---|---|---|---|
| L-01 | Partida | reset (EN) com a placa parada e deitada | `[mpu] WHO_AM_I = 0x68`; `[calib] offsets ...` | | [ ] |
| L-02 | Rede | esperar ~10 s | `[wifi] conectado, IP 192.168.155.x`; `[mqtt] conectado; status=online` | | [ ] |
| L-03 | Broker | olhar a Janela 1 | `New client connected from 192.168.155.x ... u'esp32'` | | [ ] |
| L-04 | Painel | inclinar a placa devagar | "Placa ONLINE"; gráfico se mexendo | | [ ] |
| L-05 | Alarme | batida forte na bancada / na placa | LED vermelho + buzzer (se montados); painel vermelho; linha no histórico; Telegram no celular (limite de 1 aviso de impacto a cada 30 s: **espere 30 s entre as batidas**) | | [ ] |
| L-06 | Histerese | sacudir a placa sem parar por ~3 s | **um** alarme, não vários | | [ ] |
| L-07 | Limiar | slider do painel em 4,0 | `[alarme] limiar 4.00 g aplicado`; "✔ placa aplicou"; batida média já não dispara. **Volte para 2,5** depois | | [ ] |
| L-08 | Queda de rede | desligar o ponto de acesso do celular e bater | LED e buzzer **funcionam**; depois de ~22 s o painel mostra OFFLINE (LWT) | | [ ] |
| L-09 | Volta da rede | religar o ponto de acesso (o notebook também caiu: confira que ele reconectou ao `FOGUETE2.0`) | reconecta sozinha; o alarme ocorrido sem rede aparece no histórico e no Telegram | | [ ] |
| L-10 | Diagnóstico | digitar `estado` + Enter no Monitor | `perdidas=0 erros_i2c=0` e `wifi=ok mqtt=ok relogio=NTP` | | [ ] |
| L-11 | Limite do Telegram | esperar 30 s; batida; ~10 s depois outra; esperar 30 s; terceira batida | 1ª: aviso. 2ª: alarme no painel, **sem** aviso. 3ª: aviso com "(+1 impacto(s)…)" | | [ ] |

> **L-08:** o notebook também fica sem internet, então o "📴 Placa OFFLINE" aparece no painel, mas pode **não** chegar no Telegram.
> **L-09:** se a placa não reconectar, veja se o IP do notebook mudou (`preparar_rede.ps1`). Se mudou, reinicie o broker e grave de novo.

**Se algo der errado:**

| Sintoma no Serial | Causa provável | O que fazer |
|---|---|---|
| `[mpu] MPU6050 nao responde` repetindo (LED piscando); ou `erros_i2c` subindo | SDA/SCL trocados ou soltos; VCC sem tensão; GND não comum | conferir D21/D22, 3V3 e GND; apertar os jumpers; EN |
| `WHO_AM_I = 0x..  (compativel, nao e o MPU6050 original)` | módulo clone (ex.: MPU6500) | **ok**, funciona; anote o valor para o relatório |
| `could not open port` ao gravar/capturar | Monitor Serial aberto | fechar o Monitor e repetir |
| `[calib] placa mexendo` / `nao esta deitada` | a placa mexeu durante a partida | deitar a placa, não tocar e apertar EN |
| `[wifi] sem conexao` repetindo | hotspot desligado, em 5 GHz ou senha errada | conferir o celular; se o hotspot mudou: refazer o `wifi.json`, rodar `.\broker_local\gerar_config.ps1` e gravar |
| `[mqtt] falhou, estado = -2` repetindo, com o Wi-Fi ok | a placa não alcança o broker (broker parado, IP mudou, firewall) | Janela 1 aberta? O IP em `[mqtt] conectando a ...` é o do passo 4? Senão: passo 4 de novo e gravar. Persistindo → **seção F** |
| `[mqtt] falhou, estado = 5` | usuário/senha não aceitos | `.\broker_local\gerar_config.ps1` e gravar de novo |
| `relogio=millis` no `estado` | celular sem dados móveis (sem NTP) | ligar os dados móveis |

---

## E. Coleta de dados reais (para calibrar, ~10 min)

**Feche o Monitor Serial antes.** Na Janela 3, uma vez para cada linha da tabela (troque `COM5`, `--segundos` e `--rotulo`):
```
D:\iot\ferramentas\venv\Scripts\python.exe "D:\Projeto sistemas microprocessados\testes\lab\capturar_csv.py" --porta COM5 --segundos 120 --rotulo repouso
```

| Rótulo (`--rotulo`) | Segundos (`--segundos`) | O que fazer durante a captura | Feito |
|---|---|---|---|
| `repouso` | 120 | nada: placa parada na bancada (mede o ruído) | [ ] |
| `leve` | 30 | ~5 batidas leves com o dedo na bancada, com uns 5 s entre elas | [ ] |
| `media` | 30 | ~5 batidas médias | [ ] |
| `forte` | 30 | ~5 batidas fortes (sem estragar nada) | [ ] |
| `mexer` | 30 | pegar a placa, andar, inclinar: **não** deveria disparar | [ ] |
| `vibracao` | 30 | vibração contínua (ex.: bater de leve sem parar) | [ ] |

Os arquivos ficam em `docs\dados\lab_<data>_<rotulo>.csv`. No fim de cada captura aparece o resumo (média, ruído, pico e alarmes): anote aqui ou tire foto da tela.

---

## F. Plano B: se a placa não conseguir chegar ao broker do notebook

Sintoma: `[mqtt] falhou, estado = -2` repetindo, com `[wifi] conectado`.

1. **Confira o básico:** Janela 1 aberta com o broker; o IP em `[mqtt] conectando a ...` é o mesmo da primeira linha do `preparar_rede.ps1`; Kaspersky → Firewall → Redes: `FOGUETE2.0` ainda **Confiável**.
2. **Broker público, sem TLS** (feche o Monitor Serial antes de gravar):
   ```
   cd "D:\Projeto sistemas microprocessados"
   .\broker_local\gerar_config.ps1 -Publico
   .\firmware\compilar.ps1 -Porta COM5
   ```
   - A placa sai do hotspot para a internet, e a conexão é de saída: o firewall não barra.
   - Acompanhe pelo **MQTT Explorer** em `broker.hivemq.com:1883`, assinando só `ufabc-db33092c/#`.
   - Alarme local, histerese e coleta de dados (seção E) funcionam igual.
3. **Painel e Telegram no plano B:** na Janela 2, `Ctrl+C` e depois:
   ```
   .\nodered\iniciar_node_red.ps1 -Perfil wokwi
   ```
   - O Node-RED vai ao mesmo broker público, com TLS: espere `Connected to broker ... broker.hivemq.com:8883` (~20 s).
   - A simulação do Wokwi tem que estar **parada**: ela publica nos mesmos tópicos.
   - No broker público qualquer um pode ler e publicar: use só em emergência.
4. Depois do lab, volte para o modo normal: `.\broker_local\gerar_config.ps1` (sem `-Publico`) e `.\nodered\iniciar_node_red.ps1` (sem `-Perfil`).

---

## G. Aproveitar o professor

- [ ] Perguntar: **Dashboard 2.0** (`/dashboard`) serve? **Telegram** serve como notificação, ou precisa de e-mail? **Prazo e formato do relatório**?
- [ ] Credenciais da turma: *a decisão de 21/11 é seguir com o broker próprio*. Só anote se o professor oferecer (host, porta, usuário, `ca.crt`, ramo de tópicos).

## H. Ao terminar

- [ ] `Ctrl+C` nas Janelas 1 e 2 (broker e Node-RED).
- [ ] Anotar no diário o que funcionou e o que não funcionou (com as fotos/resumos da seção E).
- [ ] Os CSVs em `docs\dados\` entram no próximo commit.
