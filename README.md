# MiniSoC AES

Projeto de verificação funcional do MiniSoC AES com SystemVerilog e UVM 1.2. A bancada usa os agentes de clock, reset, SPI e memória para configurar o DUT, habilitar o PLL e executar operações de criptografia e descriptografia.

O modelo de referência `aes_refmod` recebe as transações dos monitores via TLM e calcula os resultados esperados com Crypto++ via DPI-C. O scoreboard compara esses resultados com os blocos reconstruídos a partir das leituras do monitor de memória.

## Estrutura

- [`minisoc-tag-v1.0/frontend/`](minisoc-tag-v1.0/frontend/) — RTL e testbenches originais.
- [`minisoc-tag-v1.0/verif/tb/`](minisoc-tag-v1.0/verif/tb/) — bancada UVM, testes, sequências, scoreboard e Makefiles.
- [`minisoc-tag-v1.0/verif/tb/refmod/`](minisoc-tag-v1.0/verif/tb/refmod/) — modelo de referência e integração DPI-C.
- [`minisoc-tag-v1.0/verif/doc/`](minisoc-tag-v1.0/verif/doc/) — documentação de verificação.

## Execução

No servidor com VCS e Crypto++ instalados, entre em `minisoc-tag-v1.0/verif/tb` e selecione `aes_encrypt_decrypt_test` em `Makefile.top`. Para rodar CBC com 4 blocos e salvar o log:

```bash
make test SEED=1 SIM_ARGS="+AES_MODE=1 +AES_BLOCKS=4" RUN_LOG=logs/aes_cbc_4blocos_seed1.log
```

Os valores de `AES_MODE` são `0` (ECB), `1` (CBC), `2` (PCBC), `3` (CFB), `4` (OFB) e `5` (CTR). `AES_BLOCKS` seleciona de 1 a 256 blocos por operação. Use `make wave` para gerar o FSDB e `make verdi` para reabri-lo. Na configuração com `cmd/aes_wave.cmd`, o Verdi carrega a lista de sinais do AES automaticamente.

Consulte o [README do ambiente de verificação](minisoc-tag-v1.0/verif/tb/README.md) para os demais comandos da bancada.

### Gerar os logs da matriz AES

Cole o bloco no Bash do servidor, dentro de `minisoc-tag-v1.0/verif/tb`. Ele compila a bancada uma vez e roda os seis modos com 1, 2, 4 e 256 blocos. Cada cenário executa criptografia e descriptografia e grava um `.log` em `verif/tb/logs/`. Uma nova execução substitui os logs com os mesmos nomes. O resumo aparece no terminal.

```bash
(
  # Cria a pasta dos logs e compila o simulador e a biblioteca DPI.
  mkdir -p logs || exit 1
  make vcs_comp || exit 1

  modes=(ecb cbc pcbc cfb ofb ctr)
  failures=0

  # Cada índice do array corresponde ao valor de AES_MODE.
  for mode in 0 1 2 3 4 5; do
    for blocks in 1 2 4 256; do
      log="logs/aes_${modes[$mode]}_${blocks}blocos_seed1.log"
      expected=$((2 * blocks))

      # Reutiliza o simulador e exige um resultado por bloco em cada direção.
      if make vcs_run UVM_TESTNAME=aes_encrypt_decrypt_test SEED=1 \
          SIM_ARGS="+AES_MODE=$mode +AES_BLOCKS=$blocks" RUN_LOG="$log" \
        && grep -qE "\[AES_CONFIG\] mode=$mode blocks=$blocks[[:space:]]*$" "$log" \
        && grep -qF "[AES_SCOREBOARD] Coincidiram $expected de $expected blocos" "$log" \
        && grep -qF '[TEST_PASS] aes_encrypt_decrypt_test' "$log" \
        && grep -qE '^UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log" \
        && grep -qE '^UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log"; then
        printf 'PASS %s\n' "$log"
      else
        printf 'FAIL %s\n' "$log"
        failures=$((failures + 1))
      fi
    done
  done

  # Retorna erro ao terminal se algum cenário falhou.
  printf '\nResultado: %d de 24 aprovados\n' "$((24 - failures))"
  exit "$((failures != 0))"
)
```

### Teste negativo do scoreboard

O teste negativo usa CBC com 4 blocos e inverte um bit na cópia do primeiro ciphertext reconstruída pelo scoreboard. As transações observadas pelo monitor e os dados na RAM continuam sendo os da operação normal do DUT.

Para reproduzir a falha na versão atual, adicione temporariamente o trecho abaixo em `verif/tb/env/aes_scoreboard.sv`, dentro de `check_phase()`. Insira-o depois do laço que monta `actual_data` com quatro palavras e antes de `if (expected.operation ...)`. O plusarg habilita a alteração somente na execução que o recebe.

```systemverilog
// Injeta uma diferença de um bit no primeiro bloco da criptografia.
if ($test$plusargs("AES_INJECT_MISMATCH") && !decrypt && index == 0)
  actual_data ^= 128'h1;
```

Em `verif/tb`, execute:

```bash
# Gera um log com nome próprio para a falha esperada.
make test UVM_TESTNAME=aes_encrypt_decrypt_test SEED=1 \
  SIM_ARGS="+AES_MODE=1 +AES_BLOCKS=4 +AES_INJECT_MISMATCH" \
  RUN_LOG=logs/aes_cbc_4blocos_falha_esperada_seed1.log
```

O log deve mostrar `AES_SCOREBOARD_MISMATCH` para `decrypt=0 index=0`, `Coincidiram 7 de 8 blocos`, `TEST_FAIL`, um `UVM_ERROR` e zero `UVM_FATAL`. Guarde o log como evidência da falha esperada e retire o trecho temporário antes de empacotar os fontes. Ao voltar à matriz, `make vcs_comp` recompila a versão normal.

## Resultados

A matriz com o scoreboard ligado diretamente ao monitor de memória registrou 24 cenários aprovados e 3.156 comparações coincidentes. Cada um dos seis modos foi exercitado nas duas direções com 1, 2, 4 e 256 blocos. O teste negativo da revisão anterior registrou a divergência proposital de um bit em CBC com 4 blocos.

Assertions e cobertura funcional ficam para etapas posteriores.
