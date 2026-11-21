# Registro de testes — ambiente MQTT no PC (Fase 0)

**Como registrar:** cada teste tem *Esperado* e *Obtido*. Em *Obtido*, cole a linha que apareceu
na tela (a evidência), não um resumo. Depois marque a caixa: `[x]` quando passou, `[!]` quando
falhou (e anote a causa logo abaixo). **Nunca cole senhas.** Se uma saída mostrar senha, apague
o trecho.

Data de início: 21/11/2026 · PC: Windows 11, Mosquitto 2.1.4 em `D:\iot\ferramentas\mosquitto`

---

## 1. Credenciais próprias (perfil `local`), testes automáticos

**O que foi criado** (`broker_local\criar_broker_local.ps1`, mesmo padrão dos scripts
`instalar_broker.sh` e `configurar_tls.sh` do professor):

- **Local:** `D:\iot\segredos\perfis\local\`, fora do git.
- **Certificados:** CA própria `AlarmeIoT-local-CA` e certificado do servidor com SAN `localhost, 127.0.0.1, 192.168.1.7`, válido até 2036.
- **ca.crt SHA-256:** `D82364D3341B03E953A23AE37986FFCDBEDCA6E6B492D1B3D7E53204CC7D4108`
- **Usuários:** `admin`, `esp32`, `painel`, `simulador` e `teste`, com senhas aleatórias de 14 caracteres (20 para o admin).
- **ACL:** uma por papel, na equipe provisória `eq01`.
- **Rede:** listener 8883 em 127.0.0.1, ainda fechado para a rede.

| # | Teste | Comando | Esperado | Obtido (21/11) | OK |
|---|---|---|---|---|---|
| T-01 | 5 etapas do professor (TCP, TLS, login, assinatura, ida e volta) | `broker_local\iniciar_broker_local.ps1` (janela 1)<br>`broker_local\testar_perfil.ps1` (janela 2) | `[SUCESSO]` | `[1/5] OK (26 ms)` · `[2/5] OK (TLSv1.3) Emissor: AlarmeIoT-local-CA` · `[3/5] OK - autenticado` · `[4/5] OK` · `[SUCESSO] A mensagem desta execucao voltou pelo topico lab/teste/ping` | [x] |
| T-02 | ACL e segurança (12 casos) | `testes\ambiente\testar_acl.ps1` (com o broker rodando) | `TODOS OS 12 CASOS PASSARAM` | `TODOS OS 12 CASOS PASSARAM` (tabela abaixo) | [x] |

Resultado do T-02:

| ID | Caso | Esperado | Obtido |
|---|---|---|---|
| A1 | teste → teste em `sensor/eq01/teste` | chega | chega |
| A2 | esp32 → painel em `sensor/eq01/accel/xyz` | chega | chega |
| A3 | painel → esp32 em `config/eq01/threshold` | chega | chega |
| A4 | simulador → painel em `sensor/eq01/alarme` | chega | chega |
| B1 | esp32 tenta escrever `config/eq01/threshold` | some | some |
| B2 | painel tenta escrever `sensor/eq01/alarme` | some | some |
| B3 | esp32 tenta escrever fora do ramo (`aula/x`) | some | some |
| B4 | teste tenta ler `sensor/eq01/accel/xyz` | some | some |
| C1 | senha errada | recusa | recusa |
| C2 | sem usuário (anônimo) | recusa | recusa |
| C3 | sem TLS na porta 8883 | recusa | recusa |
| C4 | `ca.crt` de outra CA (servidor "impostor") | recusa | recusa |

> **Lição para o relatório:** nos casos B, o cliente **não recebe erro nenhum**. A publicação
> some, e só o registro do broker (`-v`) mostra
> `Denied PUBLISH from ... 'config/eq01/threshold'`. É exatamente o sintoma "publica sem erro e
> ninguém recebe" do manual da VPS (§13.1). Quando algo "não chega", olhe a janela do broker.

---

## 2. Projeto 1, guiado (manual *MQTT no Windows*, caps. 3–11)

**Diferenças em relação ao manual:**

- **Pasta:** onde o manual diz `cd "C:\Program Files\mosquitto"`, use `cd D:\iot\ferramentas\mosquitto`.
- **Serviço:** o serviço `mosquitto` está em início **Manual** e parado, então o P1-03 vai mostrar `Stopped`. Isso é o esperado.
- **Duas janelas:** abra duas janelas comuns do PowerShell, **Janela R** (receptor) e **Janela E** (emissor). Uma terceira, como **administrador**, é usada só para `Start-Service`/`Stop-Service`.

### Caps. 3–5: verificação e primeiro teste

| # | Janela | Comando | Esperado | Obtido | OK |
|---|---|---|---|---|---|
| P1-01 | qualquer | `Test-Path "D:\iot\ferramentas\mosquitto\mosquitto.exe"` | `True` | | [ ] |
| P1-02 | qualquer | `Test-Path "D:\iot\ferramentas\mosquitto\mosquitto_pub.exe"`<br>`Test-Path "D:\iot\ferramentas\mosquitto\mosquitto_sub.exe"` | `True` e `True` | | [ ] |
| P1-03 | qualquer | `Get-Service -Name mosquitto \| Select-Object Status, Name, StartType` | `Stopped mosquitto Manual` | | [ ] |
| P1-04 | admin | `Start-Service -Name mosquitto`<br>`Get-Service -Name mosquitto` | `Running` | | [ ] |
| P1-05 | qualquer | `[Environment]::GetEnvironmentVariable("MOSQUITTO_DIR", "Machine")` | `D:\iot\ferramentas\mosquitto` | | [ ] |
| P1-06 | qualquer | `Select-String -Path "D:\iot\ferramentas\mosquitto\mosquitto.conf" -Pattern '^\s*[^#\s]'` | nada impresso (arquivo original → modo local) | | [ ] |
| P1-07 | R | `cd D:\iot\ferramentas\mosquitto`<br>`.\mosquitto_sub.exe -h 127.0.0.1 -p 1883 -t "teste" -v` | fica aguardando, sem erro | | [ ] |
| P1-08 | E | `cd D:\iot\ferramentas\mosquitto`<br>`.\mosquitto_pub.exe -h 127.0.0.1 -p 1883 -t "teste" -m "Ola, MQTT!"` | na Janela R: `teste Ola, MQTT!` | | [ ] |
| P1-09 | E | `.\mosquitto_pub.exe -h 127.0.0.1 -p 1883 -t "teste" -m "Segunda mensagem"` | Janela R com 2 linhas | | [ ] |

### Caps. 8–11: envios, diagnóstico, curingas e retenção

| # | Janela | Comando | Esperado | Obtido | OK |
|---|---|---|---|---|---|
| P1-10 | E | `.\mosquitto_pub.exe -h 127.0.0.1 -p 1883 -t "teste" -l` e digite 3 linhas (Ctrl+C sai) | cada linha aparece na R | | [ ] |
| P1-11 | E | laço do §8.2 (`$contador = 1; while ($true) { ... }`), Ctrl+C para parar | `teste Mensagem 1`, `2`, `3`… a cada ~1 s | | [ ] |
| P1-12 | qualquer | `Test-NetConnection -ComputerName 127.0.0.1 -Port 1883` | `TcpTestSucceeded : True` | | [ ] |
| P1-13 | qualquer | `Get-NetTCPConnection -LocalPort 1883 -State Listen \| ForEach-Object { Get-Process -Id $_.OwningProcess }` | processo `mosquitto` | | [ ] |
| P1-14 | R | Ctrl+C e depois `.\mosquitto_sub.exe -h 127.0.0.1 -p 1883 -t "teste" -v -d` | `received CONNACK (0)` e `received SUBACK` | | [ ] |
| P1-15 | 2ª R | mesma assinatura em outra janela e publicar uma vez | as **duas** janelas recebem | | [ ] |
| P1-16 | R | `.\mosquitto_sub.exe -h 127.0.0.1 -p 1883 -t "laboratorio/+" -v`; publicar em `laboratorio`, `laboratorio/umidade` e `laboratorio/sala1/umidade` | só `laboratorio/umidade` chega | | [ ] |
| P1-17 | R | `.\mosquitto_sub.exe -h 127.0.0.1 -p 1883 -t '$SYS/broker/version' -v` | `mosquitto version 2.1.4` | | [ ] |
| P1-18 | E, depois R | `.\mosquitto_pub.exe -h 127.0.0.1 -p 1883 -t "teste/retido" -m "25" -r` e **depois** assinar `teste/retido` | `teste/retido 25` mesmo publicado antes | | [ ] |
| P1-19 | E | `.\mosquitto_pub.exe -h 127.0.0.1 -p 1883 -t "teste/retido" -n -r` e assinar de novo | não chega mais nada | | [ ] |

### Cap. 14: atividades A–D

| # | Atividade | Esperado | Obtido | OK |
|---|---|---|---|---|
| A | Publicar `Mensagem de <seu nome sem acento>` no tópico `teste` | a linha aparece na R | | [ ] |
| B | Com a R em `teste`, publicar em `outro`; depois mudar a R para `outro` e publicar de novo | 1ª não chega; 2ª chega | | [ ] |
| C | Reescrever o laço para parar sozinho após 5 envios | `Mensagem 1` … `Mensagem 5` e o prompt volta | | [ ] |
| D | (1) parar só a R e rodar `Get-Service mosquitto`<br>(2) `Stop-Service mosquitto` (admin) e consultar<br>(3) `Start-Service` e reabrir a R | (1) `Running` (2) `Stopped` (3) `Running` e a R volta a receber | | [ ] |

<details><summary>Dica para a atividade C (só abra depois de tentar)</summary>

Troque `while ($true)` por uma condição sobre `$contador`, ou use
`for ($i = 1; $i -le 5; $i++) { ... }`.
</details>

### Questões para estudo (cap. 14; conferir com o Apêndice C)

1. O que cada comando responde: `Test-Path`, `Get-Service` e `Test-NetConnection`? Por que nenhum substitui a chegada da mensagem?
   - R:
2. Se `StartType = Automatic` e `Status = Stopped`, o que se conclui?
   - R:
3. Quais tópicos casam com `laboratorio/+`? (`laboratorio`, `laboratorio/umidade`, `laboratorio/sala1/umidade`)
   - R:
4. Por que o ESP32 não pode usar `127.0.0.1` para chegar ao broker do PC?
   - R:
5. Por que `-t '$SYS/broker/version'` usa aspas simples?
   - R:
6. Além de estar rodando, o que o PC precisa para aceitar a placa?
   - R:
7. Por que uma mensagem retida continua lá depois do RST da placa?
   - R:

### §13.2: broker aberto à rede local (sem placa, só a parte do PC)

> A regra de firewall e a troca do perfil de rede para *Private* **só serão feitas na Fase 3**,
> quando a placa chegar. São alterações de sistema e vão ser registradas no `INSTALACOES.md`.
> O teste abaixo parte do próprio PC, não atravessa o firewall e não precisa delas.

| # | Janela | Comando | Esperado | Obtido | OK |
|---|---|---|---|---|---|
| P1-20 | admin | `Stop-Service -Name mosquitto` (libera a 1883) | `Stopped` | | [ ] |
| P1-21 | qualquer | ver bloco abaixo da tabela | arquivo criado | | [ ] |
| P1-22 | B | `cd D:\iot\ferramentas\mosquitto`<br>`.\mosquitto.exe -c "$HOME\mosquitto_lab.conf" -v` | `Config loaded from ...` e **sem** `local only mode` (ver nota do firewall abaixo) | | [ ] |
| P1-23 | qualquer | `ipconfig`: anotar o IPv4 do Wi-Fi | IP do PC (hoje 192.168.1.7) | | [ ] |
| P1-24 | qualquer | `Test-NetConnection -ComputerName <IP_DO_PC> -Port 1883` | `TcpTestSucceeded : True` | | [ ] |
| P1-25 | qualquer | `Get-NetConnectionProfile` (só olhar; não alterar agora) | anotar `NetworkCategory` | | [ ] |
| P1-26 | B | Ctrl+C na Janela B | broker encerrado | | [ ] |

Comando do P1-21 (copie inteiro):

```powershell
"listener 1883`nallow_anonymous true" | Set-Content -Encoding ascii "$HOME\mosquitto_lab.conf"
```

> **Nota do firewall (P1-22):** ao escutar em todas as interfaces, o Windows pode abrir o aviso
> *"O Firewall do Windows bloqueou alguns recursos deste aplicativo"*.
> - **Não clique em Cancelar:** isso cria uma regra de **bloqueio** que depois atrapalha o ESP32.
> - **O que fazer:** marque só **Redes privadas** e clique em **Permitir**.
> - **Depois:** me avise para eu registrar a regra criada na seção C do `INSTALACOES.md`.

---

## 3. A mesma coisa no nosso broker seguro (8883, TLS + login + ACL)

Esta seção mostra o que muda quando o broker é igual ao da turma. Abra três janelas:

- **Janela B:** `D:\Projeto sistemas microprocessados\broker_local\iniciar_broker_local.ps1`
- **Janelas R e E:** carregue o perfil sem mostrar a senha na tela, rodando isto em cada uma:

```powershell
cd D:\iot\ferramentas\mosquitto
$p = Get-Content D:\iot\segredos\perfis\local\perfil.json -Raw | ConvertFrom-Json
$s = @("-h", "127.0.0.1", "-p", "8883", "--cafile", $p.ca)
```

| # | Janela | Comando | Esperado | Obtido | OK |
|---|---|---|---|---|---|
| S-01 | R | `.\mosquitto_sub.exe @s -u painel -P $p.usuarios.painel.senha -t "sensor/eq01/#" -v` | aguardando | | [ ] |
| S-02 | E | `.\mosquitto_pub.exe @s -u esp32 -P $p.usuarios.esp32.senha -t "sensor/eq01/alarme" -m '{"impacto":true}'` | chega na R | | [ ] |
| S-03 | E | `.\mosquitto_pub.exe @s -u esp32 -P $p.usuarios.esp32.senha -t "sensor/eq01/teste" -m "proibido"` | **não** chega; a Janela B mostra `Denied PUBLISH` | | [ ] |
| S-04 | E | `.\mosquitto_pub.exe -h 127.0.0.1 -p 8883 -t teste -m x` (sem TLS) | erro, porque a conexão foi recusada | | [ ] |
| S-05 | E | `.\mosquitto_pub.exe @s -u esp32 -P errada -t teste -m x` | `not authorised` | | [ ] |
| S-06 | qualquer | MQTT Explorer: host `127.0.0.1`, porta 8883, *Encryption* ligado, *Validate certificate* ligado, *Advanced → Certificates → Server Certificate (CA)* = `D:\iot\segredos\perfis\local\ca.crt`, usuário `admin` | árvore com `sensor/eq01/...` | | [ ] |

---

## 4. Quando o professor passar as credenciais da turma

Pendente. Passos:

1. Copiar `broker_local\perfil.exemplo.json` para `D:\iot\segredos\perfis\turma\perfil.json` e preenchê-lo.
2. Colocar o `ca.crt` da turma em `D:\iot\segredos\perfis\turma\`.
3. Rodar `broker_local\usar_perfil.ps1 turma`.

| # | Comando | Esperado | Obtido | OK |
|---|---|---|---|---|
| U-01 | `broker_local\testar_perfil.ps1` | `[SUCESSO]` | | [ ] |
| U-02 | `testes\ambiente\testar_acl.ps1` | os casos A passam (os B/C dependem da ACL do professor) | | [ ] |
| U-03 | conferir `Get-FileHash ca.crt` com o resumo passado pelo professor | iguais | | [ ] |
