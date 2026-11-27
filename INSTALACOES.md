# Inventário de instalações do projeto

Objetivo: tudo o que for instalado **para este projeto** fica em `D:\iot\ferramentas\`. Cada
item é registrado aqui, junto com os rastros fora do D: (serviço, PATH, firewall, cache), para
ser removido no fim sem deixar o PC poluído.

> **Regra:** antes de instalar, anotar aqui. Depois de instalar, conferir os rastros e completar a linha.

---

## A. Já existia antes do projeto (NÃO desinstalar por causa do projeto)

| Programa | Local | Observação |
|---|---|---|
| Arduino IDE 2 | `C:\Users\lucas\AppData\Local\Programs\Arduino IDE` | já instalado |
| Core ESP32 3.3.10 (Arduino) | `C:\Users\lucas\AppData\Local\Arduino15\packages\esp32` | já instalado |
| Node.js v24.18.0 | `C:\Program Files\nodejs` | já instalado |
| Python 3.14.2 | `C:\Users\lucas\AppData\Local\Python` | já instalado |
| uv (gerenciador Python) | via WinGet | já instalado |
| TeX Live 2026 (beamer, abntex2, tikz, pgfplots, circuitikz, siunitx, minted) | `D:\texlive\2026` | já instalado; nada a acrescentar |
| Git for Windows 2.56 (inclui o OpenSSL 3.5, usado para gerar os certificados do broker local) | `D:\Git` | já instalado; o OpenSSL usado é `D:\Git\ucrt64\bin\openssl.exe` |

Situação levantada em 21/11/2026: Mosquitto, MQTT Explorer e Node-RED **não** estavam
instalados; `Documents\Arduino\libraries` estava vazia; `paho-mqtt` não existia no Python.

---

## B. Instalado para o projeto

| # | Data | Programa / versão | Onde ficou | Rastros fora de `D:\iot` | Como remover |
|---|---|---|---|---|---|
| 1 | 21/11 | **Mosquitto 2.1.4** (broker + `mosquitto_pub`/`sub`/`passwd`) — instalador oficial, silencioso | `D:\iot\ferramentas\mosquitto` | • serviço Windows `mosquitto` (deixado **parado, início Manual**)<br>• variável de ambiente do sistema `MOSQUITTO_DIR = D:\iot\ferramentas\mosquitto` (o PATH **não** foi alterado)<br>• entrada em *Aplicativos instalados* | `D:\iot\ferramentas\mosquitto\Uninstall.exe` (como admin) e conferir que o serviço, o PATH e o `MOSQUITTO_DIR` sumiram |
| 2 | 21/11 | **MQTT Explorer 0.3.5** (versão portátil, `.exe` único) | `D:\iot\ferramentas\mqtt-explorer\MQTT-Explorer-0.3.5.exe` | ao abrir pela primeira vez, cria configurações em `%APPDATA%\MQTT-Explorer` | apagar o `.exe` e `%APPDATA%\MQTT-Explorer` |
| 3 | 21/11 | **Node-RED 5.0.10** (instalação local com npm, não global) | `D:\iot\ferramentas\node-red` (programa) e `...\node-red\dados` (userDir: fluxos, credenciais, settings) | nenhum | apagar a pasta |
| 4 | 21/11 | **@flowfuse/node-red-dashboard 1.37.0** (Dashboard 2.0) e **node-red-contrib-telegrambot 19.0.5** | `D:\iot\ferramentas\node-red\dados\node_modules` | nenhum | junto com a pasta do item 3 |
| 5 | 21/11 | Cache do npm usado nas instalações | `D:\iot\ferramentas\npm-cache` | nenhum | apagar a pasta |
| 6 | 21/11 | **venv Python 3.14** + **paho-mqtt 2.2.0** (criado com uv) | `D:\iot\ferramentas\venv` (cache do uv em `D:\iot\ferramentas\uv-cache`) | nenhum | apagar as duas pastas |
| 7 | 21/11 | Bibliotecas Arduino **PubSubClient 2.8** e **ArduinoJson 7.4.3** | `D:\iot\ferramentas\arduino-sketchbook\libraries` | nenhum (ver item 1 da seção C) | apagar a pasta |
| 8 | 21/11 | Pasta de compilação (`--build-path`) dos testes com arduino-cli | `D:\iot\ferramentas\arduino-build` | nenhum | apagar a pasta |
| 9 | 21/11 | Instaladores baixados e logs de teste | `D:\iot\downloads` | nenhum | apagar a pasta |
| 11 | 21/11 | **ziglang 0.17.1** (pacote Python com o compilador zig/clang, usado como compilador C++ do PC para os testes da lógica de detecção). Cerca de 360 MB. | dentro do venv: `D:\iot\ferramentas\venv\Lib\site-packages\ziglang`; cache de compilação em `D:\iot\ferramentas\zig-cache` | nenhum: o cache do zig, que iria para `%LOCALAPPDATA%\zig`, é redirecionado pelo `testes\deteccao\rodar_testes.ps1` (variáveis `ZIG_GLOBAL_CACHE_DIR`/`ZIG_LOCAL_CACHE_DIR`) | `uv pip uninstall ziglang` ou junto com o venv (item 6); apagar `zig-cache`; conferir que `%LOCALAPPDATA%\zig` não existe |
| 12 | 21/11 | **pyserial 3.5** (Python), para capturar o CSV do Monitor Serial (`testes\lab\capturar_csv.py`) | dentro do venv (`D:\iot\ferramentas\venv`) | nenhum | junto com o venv (item 6) |
| 10 | 21/11 | *(não é programa)* Credenciais próprias: CA, certificados, `passwd`, `aclfile`, `mosquitto.conf` e `perfil.json` do perfil `local` | `D:\iot\segredos\perfis\local\` + `D:\iot\segredos\perfil-ativo.txt` | nenhum: os temporários vão para `%TEMP%` e são apagados pelo próprio script | apagar a pasta (ver item 6 da seção E) |

**Como usar no dia a dia**
- **Mosquitto:** onde os manuais dizem `cd "C:\Program Files\mosquitto"`, use `cd D:\iot\ferramentas\mosquitto` e siga com `.\mosquitto_sub.exe ...` igual aos manuais. Para uma sessão sem `cd` (como no manual da VPS §2.2): `$env:Path += ";D:\iot\ferramentas\mosquitto"`.
  O serviço fica parado; para usá-lo: `Start-Service mosquitto` (admin). Para o broker manual dos manuais: `mosquitto -c "$HOME\mosquitto_lab.conf" -v`.
- **Node-RED:** dar dois cliques em `D:\iot\ferramentas\node-red\iniciar-node-red.cmd` (ou executar no PowerShell). Editor em http://127.0.0.1:1880 e Dashboard 2.0 em http://127.0.0.1:1880/dashboard (a página só aparece depois do primeiro Deploy com nós de painel). O editor só aceita conexões do próprio PC (`uiHost: "127.0.0.1"` em `dados\settings.js`).
- **MQTT Explorer:** executar `D:\iot\ferramentas\mqtt-explorer\MQTT-Explorer-0.3.5.exe`.
- **Python do projeto:** `D:\iot\ferramentas\venv\Scripts\python.exe script.py` (ou ativar com `D:\iot\ferramentas\venv\Scripts\Activate.ps1`).
- **Arduino IDE:** já enxerga as bibliotecas novas (o sketchbook foi movido para o D:, ver seção C).

**Verificações feitas em 21/11**
- Mosquitto: broker temporário na porta 18830 → `mosquitto_sub` recebeu `teste Ola, MQTT!`; `teste_sem_instalar.py localhost --sem-tls --anonimo` → **[SUCESSO]** (etapa E0 do manual da VPS).
- Node-RED: iniciou sem erros, escutando só em `127.0.0.1:1880`, com o módulo do Telegram carregado.
- Arduino: `MqttEsp32Mosquitto.ino` compilado para ESP32-S3 (core 3.3.10, CDC On Boot) → 68% da flash, 14% da RAM; depois da troca de placa, para o **DOIT ESP32 DEVKIT V1** (`esp32:esp32:esp32doit-devkit-v1`) → 69% da flash, 14% da RAM. Pela linha de comando, usar `--config-file "$HOME\.arduinoIDE\arduino-cli.yaml"`, senão o arduino-cli não acha as bibliotecas do D:. Nenhum arquivo novo foi criado no cache do C: (`%LOCALAPPDATA%\arduino`).
- Os dois executáveis baixados (Mosquitto e MQTT Explorer) **não têm assinatura digital** (normal nesses projetos); foram baixados por HTTPS dos sites oficiais (mosquitto.org e GitHub do autor).

---

## C. Alterações de sistema feitas para o projeto (desfazer no fim)

| # | Data | Alteração | Comando para desfazer |
|---|---|---|---|
| 1 | 21/11 | **Sketchbook do Arduino IDE** mudou de `c:\Users\lucas\OneDrive\Documentos\Arduino` para `D:\iot\ferramentas\arduino-sketchbook` (linha `directories.user` de `%USERPROFILE%\.arduinoIDE\arduino-cli.yaml`). **Efeito colateral:** enquanto valer, a IDE **não enxerga** suas bibliotecas antigas do OneDrive (MPU6050, MT6701-arduino, Simple FOC) nem os sketches de lá no menu Sketchbook; os arquivos continuam intactos. | Copiar de volta o original: `Copy-Item D:\iot\ferramentas\backup-config\arduino-cli.yaml.original "$HOME\.arduinoIDE\arduino-cli.yaml"` (com a IDE fechada), ou IDE → Preferences → Sketchbook location |
| 2 | 21/11 | Serviço `mosquitto` com tipo de início alterado de Automático para **Manual** | removido junto com a desinstalação (item B1) |
| — | 21/11 | *(dentro do D:)* `node-red\dados\settings.js`: `credentialSecret: false` (o arquivo de credenciais só tem referências `${...}`) e `contextStorage` com `arquivo` (histórico em `node-red\dados\context\`). Cópia anterior em `D:\iot\ferramentas\backup-config\node-red-settings.js.antes-fase2` | some junto com a pasta `D:\iot\ferramentas` |
| 3 | 21/11 | Arquivo `C:\Users\lucas\mosquitto_lab.conf` (2 linhas, criado no teste P1-21 do manual §13.2) | `Remove-Item "$HOME\mosquitto_lab.conf"` |
| 4 | 22/11 | Perfil da rede do hotspot **`FOGUETE2.0 2`** mudado de Public para **Private** (ensaio do lab 25/11). *(Correção 27/11: ensaio de **outro grupo**, não deste PC nem desta equipe.)* | `Set-NetConnectionProfile -InterfaceAlias "Wi-Fi" -NetworkCategory Public` (admin, conectado ao hotspot) |
| 5 | 22/11 | **Kaspersky → Firewall → Redes:** rede `FOGUETE2.0` marcada como **Confiável**. *(Correção 27/11: ensaio de **outro grupo**, não deste PC nem desta equipe.)* | Kaspersky → Configurações → Proteção → Firewall → Redes → `FOGUETE2.0` → voltar para *Rede pública* |
| 6 | 22/11 | **Kaspersky → Firewall → Regras de aplicativos:** `D:\iot\ferramentas\mosquitto\mosquitto.exe` liberado para conexões (aplicativos permitidos) | Kaspersky → Firewall → Regras de aplicativos → `mosquitto.exe` → remover a regra (ou some ao desinstalar o Mosquitto, item B1) |
| 7 | 24/11 | **Kaspersky → Exclusões (três arquivos):** `D:\iot\ferramentas\mosquitto\mosquitto_sub.exe`, `D:\iot\ferramentas\mosquitto\mosquitto_pub.exe` e `D:\iot\ferramentas\mqtt-explorer\MQTT-Explorer-0.3.5.exe`. Motivo: em 24/11, 19:59, o Kaspersky os pôs em quarentena como `PDM:Trojan.Win32.Generic` (detecção por comportamento, provável falso positivo). Restaurados no mesmo dia. Conferência: o instalador do Mosquitto tem o mesmo SHA-256 do catálogo winget (`034017c8…b9e7c8`); o MQTT Explorer é idêntico, byte a byte, ao do GitHub do autor (SHA-256 `f155b7e96d0d5c666b1a446e56ae22859276149d61cd981049099bf0a1114886`) e esse hash deu **limpo** no OpenTip do Kaspersky (consulta manual em 24/11). | Kaspersky → Configurações → Ameaças e exclusões → Gerenciar exclusões → remover as três entradas (elas **não** somem ao apagar os arquivos) |

<!-- Exemplos esperados nas próximas fases:
| 1 | | Regra de firewall "Mosquitto 1883 (aula)" | Remove-NetFirewallRule -DisplayName "Mosquitto 1883 (aula)"  (admin) |
| 2 | | Perfil da rede "<SSID>" mudado para Private | Set-NetConnectionProfile -InterfaceAlias "Wi-Fi" -NetworkCategory Public  (admin) |
| 3 | | Exclusão no antivírus para o IP do broker / porta 8883 | remover nas configurações do antivírus |
| 4 | | Pasta de sketchbook do Arduino IDE apontada para D: | Arduino IDE → Preferências → Sketchbook location → voltar ao original |
-->

---

## D. Como cada ferramenta será instalada no D: (plano)

| Ferramenta | Método para ficar no D: | Rastro inevitável no C: |
|---|---|---|
| **Mosquitto 2.x** | Instalador oficial com pasta de destino `D:\iot\ferramentas\mosquitto` (`/S /D=...`). Os comandos dos manuais usam `C:\Program Files\mosquitto` → trocar por esse caminho. | Registro do desinstalador; serviço `mosquitto`, se escolhido no instalador |
| **MQTT Explorer** | Versão **portátil** (`.exe` único) em `D:\iot\ferramentas\mqtt-explorer\` | Configurações em `%APPDATA%\MQTT-Explorer` (pequeno) |
| **Node-RED** | `npm install node-red` **local** em `D:\iot\ferramentas\node-red\`, com `--cache D:\iot\ferramentas\npm-cache`; executar com `--userDir D:\iot\ferramentas\node-red\dados` | nenhum (não usar `npm -g`, que vai para `%APPDATA%\npm`) |
| Nós extras do Node-RED (`@flowfuse/node-red-dashboard`, `node-red-contrib-telegrambot`) | Instalados dentro do `userDir` acima, pela paleta | nenhum |
| **Python: paho-mqtt** | venv em `D:\iot\ferramentas\venv` (com `UV_CACHE_DIR=D:\iot\ferramentas\uv-cache`) | nenhum |
| **Bibliotecas Arduino** (PubSubClient, ArduinoJson) | Mudar o *Sketchbook location* da IDE para `D:\iot\ferramentas\arduino-sketchbook` antes de instalar | Preferência da IDE (desfazer no item C) |
| Core ESP32 3.3.12 *(opcional)* | **Não atualizar** — a 3.3.10 atende; a atualização iria para o `Arduino15` no C: | — |
| Wokwi | Usar no navegador (wokwi.com): nada a instalar | — |
| LaTeX | Já completo no D: | — |

---

## F. Segundo PC (notebook da Júlia, 27/11) — só disco C:

Os scripts esperam `D:\iot`. Neste PC, `D:` é um apelido: `subst D: C:\disco_d` (**some ao reiniciar**: rodar de novo
após cada reinício). Tudo abaixo fica em `C:\disco_d\iot\` (= `D:\iot\`).

| Item | Onde ficou | Rastros fora de `C:\disco_d` | Como remover |
|---|---|---|---|
| Já existiam: Arduino IDE 2, core esp32 **3.3.12**, PubSubClient 2.8 e ArduinoJson 7.4.3 (sketchbook no OneDrive), Node.js 22.23, Python 3.13, uv, Git 2.55, MiKTeX | — | — | não desinstalar |
| **Mosquitto 2.1.4** (SHA-256 igual ao da seção B) | `C:\disco_d\iot\ferramentas\mosquitto` | serviço `mosquitto` (parado, Manual), `MOSQUITTO_DIR`, entrada em Aplicativos | `Uninstall.exe` como admin |
| **MQTT Explorer 0.3.5** portátil (SHA-256 `f155b7e9…`, igual ao da seção B) | `...\ferramentas\mqtt-explorer` | `%APPDATA%\MQTT-Explorer` | apagar |
| **Node-RED 5.0.10** + Dashboard 2.0 1.37.0 + telegrambot 19.0.5; `settings.js` com `uiHost`, `credentialSecret: false`, `contextStorage` | `...\ferramentas\node-red` (cache npm em `...\npm-cache`) | nenhum | apagar |
| **venv Python 3.13** + paho-mqtt 2.2.0, pyserial 3.5, ziglang 0.17.1 | `...\ferramentas\venv` | cache do pip em `%LOCALAPPDATA%\pip\cache` | apagar a pasta e o cache |
| **PowerShell 7.7.0 portátil** (os scripts não funcionam no Windows PowerShell 5.1: a saída do openssl vira erro) | `...\ferramentas\pwsh` | nenhum | apagar |
| Credenciais do perfil `local` (CA própria, 5 usuários, ACL) — T-02 refeito: 12/12 | `C:\disco_d\iot\segredos\perfis\local` | nenhum | apagar |

| Regra do Firewall do Windows **`Mosquitto 8883 (alarme IoT)`**: entrada TCP 8883, **só da sub-rede local**, qualquer perfil. A rede `SisMic` foi deixada como **Pública** de propósito (é compartilhada com a turma) | Firewall do Windows | — | `Remove-NetFirewallRule -DisplayName 'Mosquitto 8883 (alarme IoT)'` (admin) |
| `wifi.json` (SisMic) e certificado do servidor reemitido para `192.168.137.38` (`preparar_rede.ps1`, 27/11) | `C:\disco_d\iot\segredos` | — | apagar |
| **Mosquitto 2.0.22 portátil** (servidor do lab; a 2.1.4 não tem `http_dir`). Instalador oficial **extraído com 7-Zip, sem instalar e sem serviço**; SHA-256 `2D3D57D918CC8CD4A0DF6C6812EDF1C3D723EE813B569354FF4A021E9E1D84BC` = catálogo winget. Instalador em `...\downloads\mosquitto` | `C:\disco_d\iot\ferramentas\mosquitto-2.0.22` | nenhum (não mexeu no serviço, no `MOSQUITTO_DIR` nem em Aplicativos) | apagar a pasta |
| **7-Zip 24.09** extraído do MSI (`msiexec /a`, sem instalar; SHA-256 do MSI = winget `EC6AF1EA…A918D8`), só para extrair o Mosquitto | `C:\disco_d\iot\downloads\7zip` | nenhum | apagar a pasta |
| Servidor do lab: `mosquitto.conf`, `aclfile`, `passwd` (feito com o `mosquitto_passwd` da 2.0.22) e logs `broker.log` / `nodered.log` | `C:\disco_d\iot\servidor-lab` | — | apagar |
| Senhas dos usuários `pagina`, `esp32`, `painel` (16 caracteres aleatórios) | `C:\disco_d\iot\segredos\servidor-lab.json` | — | apagar |
| Página do servidor: `alarme.html` (fonte em `servidor_lab\web\`) + `mqtt.min.js` 5.10.1 (unpkg) | **`C:\mqtt-web`** (caminho do roteiro do professor) | a própria pasta, fora do `C:\disco_d` | `Remove-Item -Recurse C:\mqtt-web` |
| Regra do Firewall do Windows **`Mosquitto 1883 e 9001 (servidor do lab)`**: entrada TCP 1883 e 9001, **só da sub-rede local**, perfis Privado e Público (criada com UAC em 27/11) | Firewall do Windows | — | `Remove-NetFirewallRule -DisplayName 'Mosquitto 1883 e 9001 (servidor do lab)'` (admin) |
| Na **placa** (NVS): chave `broker`, só se o comando `broker <ip>` for usado | ESP32 | — | comando `broker apagar` no Monitor Serial |

Rodar os scripts neste PC: `D:\iot\ferramentas\pwsh\pwsh.exe -ExecutionPolicy Bypass -File .\caminho\script.ps1`.
Limpeza: Mosquitto pelo `Uninstall.exe`, as duas regras de firewall, `Remove-Item -Recurse C:\mqtt-web`, depois `subst D: /D` e apagar `C:\disco_d`.
O complemento `node-red-contrib-telegrambot` continua instalado no Node-RED, mas o fluxo não o usa desde 27/11 (sai junto com a pasta do Node-RED).

---

## E. Roteiro de limpeza final (após 11/12/2026)

1. Parar o Node-RED, o broker manual e o MQTT Explorer.
2. Mosquitto: executar `D:\iot\ferramentas\mosquitto\Uninstall.exe` (como admin); conferir `Get-Service mosquitto` (não deve existir) e a variável `MOSQUITTO_DIR`; se sobrar: `[Environment]::SetEnvironmentVariable('MOSQUITTO_DIR',$null,'Machine')` (admin).
3. Desfazer todas as linhas da seção C (firewall, perfil de rede, antivírus, sketchbook).
4. Apagar `D:\iot\ferramentas\` inteira.
5. Apagar `%APPDATA%\MQTT-Explorer` (se existir).
6. `D:\iot\segredos\`: guardar o que for preciso em local seguro e apagar o resto.
7. Conferir em *Configurações → Aplicativos instalados* que não restou nada do projeto.
