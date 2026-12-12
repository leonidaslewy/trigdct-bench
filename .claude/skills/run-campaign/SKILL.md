---
name: run-campaign
description: Procedimento para executar campanhas de medição do trigdct-bench nas duas máquinas (x86_64-linux e arm64-darwin) — pré-condições, runner `src/sh/run_campaign.sh`, captura automática de metadados, controle do viés de medição, contadores de hardware e regras da metodologia em duas fases. Use sempre que for rodar `make run`, coletar dados, medir tempo, preparar uma máquina para medir, investigar ruído ou falhas de medição, ou escrever ou alterar o runner e `src/sh/capture_metadata.sh`.
---

# Execução de campanhas

## Metodologia em duas fases
- Fase 1, esta skill: executar o design e coletar dados e metadados automaticamente.
- Fase 2, skill `data-analysis`: analisar depois, sem tocar nos dados brutos.
- O runner nunca calcula estatística e a análise nunca executa o binário. Separar as fases permite reanalisar os
  mesmos dados de vários jeitos e obriga a registrar tudo na coleta: se faltar uma variável, a campanha inteira é
  refeita como campanha nova.

## Pré-condições
O runner verifica cada uma e aborta se alguma falhar.
1. `build/bench` e `build/check` existem e `build/check` passa nesta máquina.
2. `git status --porcelain` vazio em `src/`, `Makefile`, `data/inputs/`, `data/reference/` e no CSV do design.
   Se não estiver, o Claude pede ao usuário que faça o commit.
3. `data/raw/<campanha>/<machine_id>/` não existe.

As duas máquinas rodam o mesmo commit e o mesmo CSV.

## Execução
- `make run CAMPAIGN=<campanha>` chama `src/sh/run_campaign.sh data/designs/<campanha>.csv`.
- Campanha longa roda desacoplada do terminal e da sessão do Claude Code, para não morrer junto com elas:
  `setsid nohup nix develop --command make run CAMPAIGN=<campanha> > build/<campanha>.log 2>&1 &`.
- Saída em `data/raw/<campanha>/<machine_id>/`:
  - `design.csv`: cópia exata do design;
  - `metadata/start/` e `metadata/end/`: captura completa da plataforma, um arquivo por comando;
  - `runs/<run_order com 4 dígitos>.csv` (stdout do bench), `.err` (stderr) e `.meta` (metadados da execução);
    no modo acc-image, também `_image.pgm.gz` (imagem reconstruída); no acc-color, `_diff.ppm.gz` (diferença
    entre a reconstrução e a foto, mais 128).
- Cada linha do design vira uma execução do binário, na ordem do CSV, a partir da raiz do repositório e com
  ambiente mínimo:
  `env -i PATH=/usr/bin:/bin TRIG_PAD=<env_pad espaços> build/bench <argumentos da linha>`.
  O tamanho do ambiente muda o alinhamento da pilha e, com ele, o desempenho; fixar todo o resto e aleatorizar
  `TRIG_PAD` pelo design espalha esse viés entre as implementações em vez de favorecer uma delas.
- Execução que termina com código diferente de 0 fica registrada com o código no `.meta`; o runner segue para a
  próxima linha e não repete nada.

## Metadados
`src/sh/capture_metadata.sh` grava a captura completa no início e no fim da campanha:
- Nas duas máquinas: `uname -a`, data e hora UTC, `git rev-parse HEAD`, `git status --porcelain`,
  `cat /sys/devices/system/clocksource/clocksource0/current_clocksource` (Linux),
  `clang --version`, `make --version`, as flags efetivas do Makefile, hash (`md5sum` ou `md5 -q`) e `nm` de
  `build/bench`, e o ambiente usado nas execuções.
- x86_64-linux: `lscpu`, `lstopo --of console`, memória total (`/proc/meminfo`), governor e frequências de
  `/sys/devices/system/cpu/cpu*/cpufreq/`, temperaturas de `/sys/class/thermal/thermal_zone*/temp`, fonte de
  energia de `/sys/class/power_supply/`, `ldd build/bench`, `/proc/loadavg`.
- arm64-darwin: `sw_vers`, `sysctl hw machdep.cpu`, `pmset -g batt`, `pmset -g therm`, `otool -L build/bench`,
  `sysctl -n vm.loadavg`. A frequência da CPU não é registrada no macOS, porque exige root.

Por execução, o `.meta` registra: início e fim em UTC, código de saída, carga do sistema e, no Linux,
temperatura máxima e frequência atual; no macOS, o estado térmico de `pmset -g therm`.

Nenhuma configuração de CPU é alterada (decisão do grupo); tudo é só registrado.

## Monitor (implementado no driver; skill `c-implementation`)
- Unidade de medida: uma região cronometrada (inner passadas pelos ângulos ou inner DCTs).
- Técnica: tempo decorrido com `CLOCK_MONOTONIC_RAW`; resolução e overhead do timer gravados em cada execução.
  Com a região durando pelo menos 10 ms, o overhead do timer fica abaixo de 0,01% da medida.
- Instrumentação: no código-fonte do driver. Relatório: uma linha CSV por execução.
- Warm-up: 3 execuções não medidas da região antes da medida. A deriva ao longo da campanha é verificada na
  análise (gráfico de sequência).

## Contadores de hardware (campanha counters)
- Servem para explicar diferenças de tempo (instruções e ciclos por operação), não para medir tempo.
- O runner reconhece a campanha pelo nome (`_counters-r` no CSV do design).
- x86_64-linux: o runner envolve cada execução com
  `perf stat -x, -e '{cycles,instructions,branch-misses,L1-dcache-loads,L1-dcache-load-misses}' -o runs/<id>.perf`.
  O processador (AMD Ryzen 5 5500U) tem 6 contadores programáveis e o watchdog NMI ocupa um, então cabem 5
  eventos; o grupo `{...}` faz os cinco contarem juntos, sem multiplexação (a coluna de fração de tempo contado
  tem de ser 100). Com `perf_event_paranoid` = 2, só o espaço de usuário é contado (`:u`). A captura de
  metadados grava a versão do perf, o `perf_event_paranoid` e o `nmi_watchdog`.
- O perf conta o processo inteiro (início, leitura das entradas, calibração do timer, warm-up e região medida).
  Por isso o design da counters tem `inner` em dois níveis (o calibrado e o dobro): a inclinação do contador
  contra o número de operações separa o custo por operação do custo fixo do processo.
- `read_campaign()` lê os `.perf` nas colunas `cycles`, `instructions`, `branch_misses`, `l1d_loads`,
  `l1d_load_misses` e `perf_running_pct`.
- arm64-darwin: `/usr/bin/time -l -o runs/<id>.time` (linhas `instructions retired` e `cycles elapsed`).
- Contadores variam muito entre execuções e entre arquiteturas: comparar só dentro da mesma máquina.

## Memória (campanha memory)
- Mede quanta memória cada implementação usa: linhas de 64 B de código e de dados que ela toca e o tamanho
  estático do seu código e dos seus dados constantes (caderno, `2026-12-11/01_memory-method.qmd`).
- O runner reconhece a campanha pelo nome (`_memory-r` no CSV do design) e roda cada execução sob o callgrind,
  com caches simuladas de 1 GiB e 4 vias, sem faltas de capacidade nem de conflito:
  `valgrind --tool=callgrind --cache-sim=yes --I1=1073741824,4,64 --D1=1073741824,4,64 --LL=1073741824,4,64
  --compress-strings=no --compress-pos=no --callgrind-out-file=runs/<id>.callgrind --log-file=runs/<id>.valgrind`.
  Grava `runs/<id>.callgrind.gz` (custos por função e por chamada) e `runs/<id>.valgrind`.
- No fim, `src/sh/capture_footprint.sh` grava em `metadata/footprint/` as seções e os símbolos dos objetos
  `build/obj/trig/*.o`, os símbolos e o disassembly do `build/bench`, os símbolos da libm e o disassembly das
  funções da libm executadas, com os md5 de tudo.
- O valgrind vem do Nix e só existe no Linux; o runner recusa campanha memory em outro sistema.
- `read_callgrind()` e `callgrind_members()` em `src/r/common.R` leem os arquivos e separam as funções de cada
  implementação.

## Ambiente de software
- Tudo roda dentro de `nix develop`: build, entradas, referência, designs, runner e análises.
- A captura de metadados grava a revisão do nixpkgs (lida do `flake.lock`), `nix --version`, `clang --version`
  e as flags de compilação.
