# Registro de testes: simulador da placa (Fase 1)

`simulador/sim_mpu.py` faz o papel do ESP32 no broker do **perfil ativo**:

- **Conexão:** TLS 8883, usuário `simulador`, ACL do papel.
- **Mensagens:** publica os mesmos tópicos e JSON do firmware.
- **Detecção:** usa a **mesma `deteccao.h`** do firmware, compilada em DLL (`deteccao_c.cpp`, zig) e chamada por `ctypes`. Não existe uma segunda implementação em Python.

| # | Teste | Esperado | Obtido (21/11) | OK |
|---|---|---|---|---|
| SIM-01 | Conexão com o broker local (TLS + login `simulador`) | conecta; `status = online` retido | `[mqtt] conectado a 127.0.0.1:8883 como sim-eq01-a3c38c (perfil 'local')`; o painel recebeu `sensor/eq01/status online` | [x] |
| SIM-02 | Dados a 10 Hz por 14 s | ~140 mensagens `accel/xyz` | **140** mensagens, ex.: `{"ax":0.023,"ay":-0.024,"az":0.996,"mag":0.996,"ts":1795302625314}` | [x] |
| SIM-03 | Impacto (`--impacto-em 3`, +4 g, 50 ms) | ALARME → NORMAL; pico igual ao do PC e do Wokwi | `IMPACTO! \|a\| = 4.30 g` (PC: 4,30; Wokwi: 4,29); painel: `"estado":"ALARME","mag":4.3,"n":1` → 3 s depois `"estado":"NORMAL"` | [x] |
| SIM-04 | Estado republicado ao conectar | `alarme` retido atualizado logo na conexão | `{"estado":"NORMAL",...,"n":0}` publicado ao conectar | [x] |
| SIM-05 | Limiar `3.0` → `abc` → `2.5` vindo do painel | aceita / rejeita mantendo 3,0 / aceita; `ack` para cada um | `{"limiar":3.0,"aceito":true}` · `{"limiar":3.0,"aceito":false}` · `{"limiar":2.5,"aceito":true}` | [x] |
| SIM-06 | ACL do papel `simulador` | nenhuma publicação negada | nenhum `Denied` no log do broker | [x] |
| SIM-07 | Saída limpa (`--duracao`) | publica `offline` antes de sair | o painel recebeu `sensor/eq01/status offline` | [x] |

**Como usar:**

1. `broker_local\iniciar_broker_local.ps1` (janela 1).
2. `simulador\rodar_simulador.ps1` (janela 2).

Comandos no terminal: `i` = impacto, `r` = rajada de 3, `v` = vibração perto do limiar, `e` = estado, `q` = sair.
