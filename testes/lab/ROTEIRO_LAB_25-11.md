# Roteiro do lab de quarta, 25/11 (Projeto 3: alarme, histerese, Telegram)

**Montagem:**
- notebook (este, com tudo no D:) + placa **ESP32 DevKit V1** e GY-521 da bancada;
- o notebook e a placa no **hotspot do celular**;
- o broker roda no notebook (perfil `local`, TLS 8883).

> No notebook, **quem controla o firewall é o Kaspersky**: as regras do Firewall do Windows estão inativas. Clientes no próprio notebook (Node-RED, MQTT Explorer) funcionam sempre. Só a placa, que chega **de fora**, pode ser barrada. Por isso existe o ensaio de terça e o plano B.

---

## A. Na terça, em casa (ensaio, ~20 min)

- [ ] **Hotspot do celular em 2,4 GHz.** O ESP32 não conecta em 5 GHz.
  - **Android:** *Ponto de acesso* → *Banda* → 2,4 GHz.
  - **iPhone:** ative *Maximizar compatibilidade*.
  - Anote o nome e a senha.
- [ ] **`D:\iot\segredos\wifi.json`** com a rede do hotspot (Bloco de Notas):
  ```json
  { "ssid": "NOME_DO_HOTSPOT", "senha": "SENHA_DO_HOTSPOT" }
  ```
- [ ] **Conectar o notebook ao hotspot** e rodar:
  ```
  & "D:\Projeto sistemas microprocessados\broker_local\preparar_rede.ps1"
  ```
  O script reemite o certificado com o IP do hotspot, abre o broker para a rede, gera o `config.h` e lista o que falta.
- [ ] Rodar **como administrador** o comando que ele mostrar para a rede ficar *Privada*:
  `Set-NetConnectionProfile -InterfaceAlias 'Wi-Fi' -NetworkCategory Private`
- [ ] **No Kaspersky:** *Configurações → Proteção → Firewall*.
  - Em **Redes**, marque a rede do hotspot como **Rede local** (ou *Confiável*).
  - Se houver *Regras de aplicativos*, permita o `D:\iot\ferramentas\mosquitto\mosquitto.exe` a **receber conexões**.
  - Os nomes dos menus mudam um pouco entre versões.
- [ ] **Teste sem placa.** Suba o broker (`broker_local\iniciar_broker_local.ps1`) e, do **celular** (ele é o roteador do hotspot), abra no navegador `https://IP_DO_NOTEBOOK:8883`:
  - **erro de certificado ou "conexão recusada/encerrada" na hora** → a porta está **aberta**;
  - **fica carregando até "tempo esgotado"** → a porta está **bloqueada**: revise o Kaspersky.
- [ ] Anotar o IP do notebook no hotspot: `__________` (costuma se repetir na mesma rede).
- [ ] Registrar no `INSTALACOES.md`, seção C, o que mudou: o perfil da rede e as regras do Kaspersky.
- [ ] Carregar o notebook e o celular. Levar um **cabo USB de dados**, não só de carga.

---

## B. Na bancada: montagem

| GY-521 / peça | Pino do ESP32 DevKit V1 |
|---|---|
| VCC / GND | 3V3 / GND |
| SDA / SCL | **GPIO 21 / GPIO 22** |
| LED vermelho (+ 220 Ω) | GPIO 26 |
| LED verde (+ 220 Ω) *(opcional)* | GPIO 27 |
| Buzzer | GPIO 25 (via transistor NPN, se houver; um buzzer pequeno de módulo pode ir direto) |
| Botão *(opcional)* | GPIO 33 e GND |

- [ ] Placa no USB → descobrir a porta:
  ```
  D:\iot\ferramentas\venv\Scripts\python.exe "D:\Projeto sistemas microprocessados\testes\lab\capturar_csv.py" --listar
  ```
  Procure a linha marcada `<- provavelmente a placa` (CP210x ou CH340).
  - **Se não aparecer porta nenhuma:** troque o cabo. Se continuar, falta o driver do chip USB (o Windows Update costuma instalar sozinho em 1 a 2 min).

## C. Na bancada: subir tudo

1. [ ] Notebook no hotspot → `broker_local\preparar_rede.ps1` (de novo: o IP pode ter mudado).
2. [ ] **Janela 1:** `broker_local\iniciar_broker_local.ps1`
3. [ ] **Janela 2:** `nodered\iniciar_node_red.ps1` → painel em http://127.0.0.1:1880/dashboard
4. [ ] **Gravar a placa:** `firmware\compilar.ps1 -Porta COMx`. Se travar em `Connecting...`, **segure o botão BOOT** da placa até começar a gravar.
5. [ ] Monitor Serial a 115200: IDE do Arduino (ou outro), na mesma porta.

## D. Testes (registrar o que aparecer)

| # | Teste | Esperado | Obtido | OK |
|---|---|---|---|---|
| L-01 | Partida | `WHO_AM_I = 0x68`; `[calib] offsets ...` (placa parada e deitada) | | [ ] |
| L-02 | Rede | `[wifi] conectado, IP ...`; `[mqtt] conectado` | | [ ] |
| L-03 | Broker (janela 1) | `New client connected ... u'esp32'` | | [ ] |
| L-04 | Painel | "Placa ONLINE"; gráfico se mexendo ao inclinar a placa | | [ ] |
| L-05 | Batida forte na bancada / na placa | LED vermelho + buzzer; painel vermelho; Telegram | | [ ] |
| L-06 | Histerese | uma sacudida contínua gera **um** alarme, não vários | | [ ] |
| L-07 | Limiar pelo slider (ex.: 4,0) | `[alarme] limiar 4.00 g aplicado`; "✔ placa aplicou"; batida média já não dispara | | [ ] |
| L-08 | Queda de rede: desligar o hotspot e bater | LED e buzzer **funcionam**; depois de ~22 s o painel mostra OFFLINE (LWT) | | [ ] |
| L-09 | Volta da rede | reconecta sozinha; o alarme ocorrido sem rede aparece no histórico e no Telegram | | [ ] |
| L-10 | Comando `estado` | `perdidas=0 erros_i2c=0` | | [ ] |

## E. Coleta de dados reais (para calibrar, ~10 min)

Feche o Monitor Serial antes: a porta só aceita um programa por vez. Para cada linha abaixo:
```
D:\iot\ferramentas\venv\Scripts\python.exe "D:\Projeto sistemas microprocessados\testes\lab\capturar_csv.py" --porta COMx --segundos S --rotulo R
```

| Rótulo (R) | Segundos (S) | O que fazer durante a captura | Feito |
|---|---|---|---|
| `repouso` | 120 | nada: placa parada na bancada (mede o ruído) | [ ] |
| `leve` | 30 | ~5 batidas leves com o dedo na bancada, com uns 5 s entre elas | [ ] |
| `media` | 30 | ~5 batidas médias | [ ] |
| `forte` | 30 | ~5 batidas fortes (sem estragar nada) | [ ] |
| `mexer` | 30 | pegar a placa, andar, inclinar: **não** deveria disparar | [ ] |
| `vibracao` | 30 | vibração contínua (ex.: bater de leve sem parar) | [ ] |

Os arquivos ficam em `docs\dados\lab_<data>_<rotulo>.csv`. No fim de cada captura aparece o resumo (média, ruído, pico e alarmes): anote aqui.

## F. Plano B: se a placa não conseguir chegar ao broker do notebook

Sintoma: `[mqtt] falhou, estado = -2` repetindo, com o Wi-Fi conectado.

1. **Tente de novo o Kaspersky:** confira o tipo da rede e a regra do `mosquitto.exe` (seção A).
2. **Broker público, sem TLS:**
   ```
   & "D:\Projeto sistemas microprocessados\broker_local\gerar_config.ps1" -Publico
   & "D:\Projeto sistemas microprocessados\firmware\compilar.ps1" -Porta COMx
   ```
   - A placa sai do hotspot para a internet, e a conexão é de saída: o firewall não barra.
   - Acompanhe pelo **MQTT Explorer** em `broker.hivemq.com:1883`, assinando só `ufabc-db33092c/#`.
   - Alarme local, histerese e coleta de dados funcionam igual.
   - O painel do Node-RED e o Telegram ficam fora (eles usam o broker com TLS).
3. Depois do lab, volte para o modo normal: `broker_local\gerar_config.ps1`.

## G. Aproveitar o professor

- [ ] Pedir as **credenciais da turma** (host, porta, usuário/senha, `ca.crt`, ramo de tópicos). O perfil `turma` já está previsto (`broker_local\perfil.exemplo.json`).
- [ ] Perguntar: Dashboard 2.0 serve? Telegram serve como notificação? Prazo e formato do relatório?
