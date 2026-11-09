# Ideias de campanhas

Campanhas propostas e ainda não planejadas. Quando uma ideia virar campanha, ela ganha uma entrada de plano no
caderno (skill `lab-notebook`), sai deste arquivo e o padrão é atualizado (skill `experiment-design`).

| Ideia | Estado | Quando |
|---|---|---|
| Juntar micro e dct num só design | proposta, aguardando o grupo | antes do piloto |
| Variar a compilação | ideia registrada | depois da E2 |
| Quantização tipo JPEG nas imagens | ideia registrada, fora do foco atual | depois da E2 |

## Juntar micro e dct num só design

Proposta de 2026-11-08. Hoje `micro` e `dct` são campanhas separadas, rodadas em momentos diferentes. A
validação "tempo da DCT ≈ N² × tempo da chamada" (skill `data-analysis`) compara as duas, então uma mudança no
estado da máquina entre elas (temperatura, carga, atualização) entra na comparação. Num tipo único (`timing`),
com o modo como coluna, as execuções dos dois modos ficam intercaladas na mesma ordem aleatória e a validação
deixa de depender do momento de cada campanha. O driver já recebe `--mode` por execução, então o runner não
muda. `accuracy` e `counters` continuam separados.

## Variar a compilação

Ideia de 2026-11-07, surgida na revisão das flags do `CLAUDE.md`. Fica para depois da E2 e entra no relatório
da E3 se houver tempo. Até lá a compilação segue como no padrão: fator secundário, fixo e registrado. Aqui ela
viraria fator primário de uma campanha própria.

### Por que vale a pena
- Na mesma máquina, a compilação pode ser aleatorizada como qualquer fator, então o efeito dela é causal. A
  diferença x86-64 × ARM64 não é: está confundida com SO, compilador e libm.
- Separa, no tempo e no erro, o que vem do algoritmo e o que vem do compilador.
- Aumenta a complexidade e a originalidade, avaliadas no OPIN da E3.

### Já verificado (clang 23.1.4, máquina x86_64-linux)
- `a*b + c` para arm64-apple-macos vira `fmadd` com as opções padrão do clang e `fmul` + `fadd` com
  `-ffp-contract=off`.
- Para x86-64 sem `-march`, sai `mulsd` + `addsd` com ou sem a flag: o conjunto básico do x86-64 não tem FMA.

### Variações candidatas
| Variação | O que muda | Previsão inicial |
|---|---|---|
| FMA: `-ffp-contract=off` (projeto) × `on` (padrão do clang) | funde multiplicação e soma; no x86-64 só tem efeito com um `-march` que inclua FMA | no ARM64, núcleos polinomiais mais rápidos (uma instrução por passo de Horner em vez de duas) e erros diferentes nos últimos bits, inclusive na DCT com libm, porque a acumulação `soma += x·cos` também é fundida; a libm em si não muda, porque já vem compilada |
| Otimização: `-O0` × `-O2` × `-O3` | inlining, desenrolamento, vetorização | `-O0` muito mais lento; `-O3` ≈ `-O2`, porque toda chamada trigonométrica passa pelo ponteiro `trig_fn`, o que impede inlining e vetorização nos laços quentes |
| Processador: sem `-march` × `-march=native` (`-mcpu=native` no ARM64) | instruções além do conjunto básico (AVX2 e FMA no x86-64) | pouco efeito com `-ffp-contract=off`; no x86-64 o efeito vem quase todo da FMA, então precisa ser cruzado com a variação de FMA |
| `-ffast-math` | permite reassociar contas, trocar divisão por recíproco e supor que não há NaN nem infinito | pode desfazer reduções de argumento compensadas, como a de Cody–Waite (reassociar `x − k·C1 − k·C2` em `x − k·(C1 + C2)`), e aumentar muito o erro nos ângulos grandes (até ~800 rad com N = 256); pode mudar `dct_angle()` e quebrar a igualdade bit a bit com a referência; pode eliminar os testes de NaN e infinito, e aí `n_nonfinite` deixa de medir falhas |
| Compilador: clang × gcc | todo o otimizador | diferenças nos núcleos; mede o efeito do compilador, que hoje fica confundido com a arquitetura entre as máquinas |

Se `-ffast-math` entrar, só as implementações são compiladas com ela; o código que mede erro e o `make check`,
nunca.

### Proposta de níveis
Cruzar todas as variações dá 2 × 3 × 2 × 2 × 2 = 48 binários. Em vez disso, poucas configurações, cada uma
respondendo a uma pergunta:

| Configuração | Pergunta |
|---|---|
| padrão do projeto | referência |
| padrão do clang (`-ffp-contract=on`) | quanto custa desligar a FMA? |
| `-O3 -march=native` | quanto o compilador tira do processador? |
| `-ffast-math` só nas implementações | quanto se ganha abrindo mão da semântica IEEE, e quanto erro isso custa? |
| gcc com as flags do projeto | qual o efeito do compilador? |

### Como entraria no projeto (a decidir)
- Fator `build` no design, um nível por configuração. O Makefile gera `build/bench-<build>` e o runner chama o
  binário indicado em cada linha do design.
- Tipo de campanha novo (`compiler`), o que exige atualizar os tipos no `CLAUDE.md` e a skill
  `experiment-design`.
- Decidir se uma configuração reprovada no `make check` (provável com `-ffast-math`) é medida mesmo assim: o
  erro dela é resultado (desfecho incorreto), não defeito do código.
- Decidir se a campanha roda nas duas máquinas ou só em uma.

## Quantização tipo JPEG nas imagens

Ideia de 2026-11-08, fora do foco atual. O JPEG perde qualidade na quantização dos coeficientes da DCT, não na
DCT em si. Hoje o modo `acc-image` mede só o erro que vem das funções trigonométricas, numa ida e volta sem
quantização. A ideia é acrescentar a quantização do JPEG (tabela padrão de luminância, com fator de qualidade
como fator do design) entre `dct2_2d` e `dct3_2d`, nos blocos de 8 × 8.

Pergunta: o erro trigonométrico de cada implementação chega a importar perto do erro da quantização? A
previsão inicial é que só as implementações de baixa precisão (Bhaskara, LUT pequena) mudem o resultado
visível, e só em qualidades altas.
