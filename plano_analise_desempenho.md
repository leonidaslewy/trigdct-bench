# Análise de Desempenho: Impacto de Micro Algoritmos Trigonométricos na DCT

## 1. Contexto e Objetivo

Este trabalho investiga como diferentes implementações de algoritmos trigonométricos (seno e cosseno) afetam o desempenho e a precisão de um algoritmo macro que os utiliza como componente interno: a **Transformada Discreta de Cosseno (DCT)**.

**Pergunta de pesquisa**: o quanto a escolha da implementação de um micro algoritmo (sin/cos) impacta o tempo de execução e o erro numérico de um algoritmo macro (DCT), e essa relação se comporta de forma diferente entre arquiteturas x86 e ARM?

---

## 2. Base Experimental (Baseline)

Definições fixas que servem de "chão comum" para todos os testes, garantindo que a única coisa variando entre execuções seja o que estamos de fato estudando.

| Item | Definição |
|---|---|
| Linguagem de implementação | C (C11), sem dependências de STL pesada |
| Arquiteturas alvo | x86-64 (notebook) e ARM64 (celular, via Termux ou NDK) |
| Ground truth (valores de referência) | Calculado em precisão arbitrária com Python + `mpmath` |
| Referência de validação da DCT | `scipy.fftpack.dct` / `numpy` |
| Tipo de DCT | DCT-II (mesma usada em JPEG), implementação direta por somatório |
| Tamanhos de bloco testados (N) | 8, 64, 256 |
| Sinais de entrada fixos | Onda senoidal pura, ruído aleatório (seed fixa), impulso unitário, bloco real 8x8 de imagem em escala de cinza |
| Flag de otimização do compilador | `-O2` fixa em todos os testes (variável controlada, não testada) |
| Tipo de dado numérico | `double` (64 bits) em todas as implementações |

---

## 3. Variáveis do Experimento

### Variáveis independentes
- **Implementação de sin/cos** (variável principal): libm padrão, Série de Taylor, CORDIC, Lookup Table + interpolação, Aproximação de Bhaskara I, Polinômio minimax (Chebyshev)
- **Arquitetura**: x86-64 vs ARM64
- **Tamanho do bloco N da DCT** (variável secundária)

### Métricas observadas (variáveis dependentes)
- Tempo de execução do micro algoritmo isolado (ns/chamada)
- Tempo de execução da DCT completa (ms)
- Erro absoluto e relativo do micro algoritmo vs. ground truth
- Erro acumulado da DCT (comparando coeficientes com ground truth)
- MSE / PSNR do sinal reconstruído via IDCT (qualidade prática)

---

## 4. Etapas Experimentais

### Etapa 1 — Implementação dos micro algoritmos
**Objetivo**: ter cada variação de sin/cos com interface intercambiável.
**Método**: implementar todas as variações com assinatura comum (`double minha_sin(double x)`, `double meu_cos(double x)`), usando ponteiros de função para trocar a implementação sem duplicar código no DCT.

### Etapa 2 — Validação de corretude dos micro algoritmos
**Objetivo**: confirmar que cada implementação está matematicamente correta antes de medir desempenho.
**Método**: gerar milhares de pontos de teste em Python (`mpmath`), rodar cada implementação em C sobre os mesmos pontos, calcular erro absoluto/relativo por algoritmo.

### Etapa 3 — Benchmark isolado dos micro algoritmos
**Objetivo**: medir tempo puro de cada variação, sem interferência do DCT.
**Método**: loop de milhões de chamadas com warm-up, medição via `clock_gettime(CLOCK_MONOTONIC)`, 20-30 repetições da bateria, uso de mediana para reduzir efeito de outliers. Executar em x86 e ARM.

### Etapa 4 — Implementação do DCT parametrizável
**Objetivo**: ter uma DCT-II que aceita qualquer implementação de sin/cos como motor interno.
**Método**: implementação direta por somatório (não a versão rápida tipo FFT-based), já que o objetivo é estressar o cálculo trigonométrico.

### Etapa 5 — Validação do DCT
**Objetivo**: confirmar corretude da implementação da DCT.
**Método**: comparar saída da DCT (usando cos padrão como motor) contra `scipy.fftpack.dct` para os mesmos sinais. Erro esperado na ordem de precisão de double (~1e-15).

### Etapa 6 — Benchmark macro (DCT completo)
**Objetivo**: gerar a matriz de dados principal do trabalho.
**Método**: para cada combinação [arquitetura] × [implementação sin/cos] × [N], rodar a DCT sobre o conjunto fixo de sinais, medindo tempo e erro. Salvar em CSV com colunas:
```
arquitetura, algoritmo, N, sinal, tempo_ms, erro_abs, erro_rel, mse_reconstrucao
```

### Etapa 7 — Análise estatística e visualização
**Objetivo**: transformar os CSVs em gráficos e tabelas comparativas.
**Método**: Python (pandas + matplotlib/seaborn):
- Tempo vs. algoritmo, separado por arquitetura (barras agrupadas)
- Erro vs. algoritmo, mesma separação
- Scatter tempo × erro por algoritmo, colorido por arquitetura (trade-off)
- Erro acumulado vs. N (propagação de erro em função do tamanho do bloco)

### Etapa 8 — Conclusões
**Objetivo**: responder à pergunta de pesquisa, discutindo se a relação tempo/erro entre algoritmos se mantém consistente entre x86 e ARM, ou se há inversões relevantes.

---

## 5. Reprodutibilidade

Como a banca dará peso alto a esse critério, o ambiente experimental precisa ser **declarativo, versionado e reconstruível** em qualquer máquina, não apenas documentado em prosa.

### 5.1 Ambiente com Nix
Usar **Nix (flakes)** para fixar exatamente as versões de compilador, Python e bibliotecas usadas, tanto no notebook (x86) quanto no ambiente ARM (se o Termux/NDK permitir; caso contrário, usar Nix ao menos para a etapa de análise em Python, que roda em ambas as arquiteturas).

Estrutura sugerida do repositório:
```
projeto/
├── flake.nix          # ambiente reprodutível (gcc/clang, python, mpmath, scipy, pandas)
├── flake.lock         # trava as versões exatas resolvidas
├── src/                # implementações em C dos micro e macro algoritmos
├── scripts/            # scripts de benchmark e coleta (shell + C)
├── analysis/           # scripts Python de validação e geração de gráficos
├── data/               # CSVs brutos gerados por execução (x86/ e arm/)
├── results/            # gráficos e tabelas finais
└── README.md           # como reproduzir do zero
```

O `flake.nix` deve fixar:
- Versão do compilador (gcc/clang) e flags de compilação
- Versão do Python e das bibliotecas (`mpmath`, `scipy`, `numpy`, `pandas`, `matplotlib`)
- Comando único de build e execução (via `nix develop` ou `nix run`)

### 5.2 Outras práticas de reprodutibilidade
| Prática | Como aplicar |
|---|---|
| Controle de versão | Git, com commits separando cada etapa (implementação, validação, benchmark, análise) |
| Sementes aleatórias fixas | Seed fixa para geração de sinais de ruído, documentada no código |
| Registro de hardware | Anotar modelo exato de CPU (x86) e SoC (ARM), frequência de clock, e se o benchmark controlou por throttling/governor de energia |
| Isolamento de ruído de medição | Desabilitar (quando possível) escalonamento de frequência dinâmico (`cpupower frequency-set --governor performance` no Linux) durante os benchmarks |
| Scripts versus execução manual | Todo o pipeline (compilar → rodar → validar → gerar gráfico) deve ser executável por um único script (`Makefile` ou script shell), nunca por passos manuais não documentados |
| Formato de dados aberto | CSV puro para os resultados brutos, sem formatos proprietários |
| Container/flake por arquitetura | Se o Nix não for viável diretamente no ARM (celular), documentar exatamente a alternativa usada (ex: Termux com versões de pacotes fixadas manualmente) e justificar a diferença |

### 5.3 Resumo de ferramentas

| Necessidade | Ferramenta |
|---|---|
| Ambiente reprodutível | Nix (flakes) |
| Código dos algoritmos | C (C11), portável x86/ARM |
| Compilação x86 | gcc/clang via Nix, no notebook |
| Compilação ARM | Termux + clang/gcc, ou cross-compile via Android NDK |
| Ground truth de alta precisão | Python + mpmath |
| Validação de referência | Python + scipy/numpy |
| Medição de tempo | `clock_gettime(CLOCK_MONOTONIC)` |
| Armazenamento de resultados | CSV |
| Análise e gráficos | Python + pandas + matplotlib/seaborn |
| Controle de versão | Git |

---

## 6. Entregáveis Esperados

1. Código-fonte completo (micro algoritmos + DCT parametrizável) versionado em Git
2. `flake.nix` funcional que reconstrói o ambiente de build e análise
3. Conjunto de CSVs brutos (x86 e ARM) na pasta `data/`
4. Gráficos finais na pasta `results/`
5. Relatório escrito com fundamentação teórica, metodologia (baseada neste documento), resultados e conclusões
6. README explicando como reproduzir todo o experimento do zero
