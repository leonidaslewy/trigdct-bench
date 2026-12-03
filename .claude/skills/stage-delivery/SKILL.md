---
name: stage-delivery
description: Requisitos, critérios de avaliação e checklist das etapas do TF do trigdct-bench (E2 parcial e E3 final, segundo a especificação) e o padrão dos slides de apresentação em Quarto beamer. Use sempre que for preparar uma apresentação ou entrega de etapa, montar ou revisar slides, conferir se o projeto atende aos critérios de avaliação, ou priorizar o que fazer antes de um prazo.
---

# Entregas por etapa

## Slides
- `slides/<etapa>.qmd` (e2 ou e3), `format: beamer`, `aspectratio: 169`, em português.
- `make slides STAGE=<etapa>` grava `slides/<etapa>.pdf`, ao lado do fonte.
- Figuras de `results/figures/` na versão para slides (10 × 5,6 pol); um resultado por slide.
- Todo deck tem um slide de uso de IA (seção 5.3 da especificação), montado a partir de `notebook/ai-log.md`.

## E2 — parcial (peso 20; 09/11 ou 11/11/2026)
Conteúdo mínimo: descrição do ambiente de teste, resultados preliminares em gráficos ou tabelas e dificuldades
com as soluções encontradas.

| Critério | Peso | Evidência no projeto |
|---|---|---|
| DESC | 1 | máquinas, SO, compilador e flags, ferramentas, como se mede |
| RESULTS | 2 | resultados do piloto em gráficos com IC: tendências e comparações |
| DIFF | 1 | entradas do tipo problema do caderno, com as soluções |
| REPRO | 2 | repositório, `make`, Nix (`flake.lock`), dados brutos imutáveis, metadados por execução |
| DOE | 2 | script do design, fatores e níveis, réplicas, aleatorização, semente |
| LITERAL | 2 | caderno e documento Quarto da campanha com interpretação escrita |
| BOAS | 2 | duas fases, runner, ambiente mínimo e padding aleatório, registro da plataforma, warm-up |
| DSBOX | 2 | R + tidyverse + Quarto |
| PRES | 2 | qualidade da apresentação |
| OPIN | 4 | progresso e validação das escolhas iniciais |

Ordem dos slides: objeto e pergunta → ambiente e métricas → projeto experimental → como medimos (duas fases) →
resultados preliminares → dificuldades e soluções → uso de IA → próximos passos.

## E3 — final e relatório (peso 70; 14/12 ou 16/12/2026)
| Setor | Critérios (peso) | Evidência no projeto |
|---|---|---|
| Grupo | DESC (2), RESUL (6), DISC (2), CONCL (4) | relatório e slides (skill `report-writing`) |
| Aplicação | REPRO (4), DOE (4), LIT (4), BOAS (4), DSBOX (4), ARTE (4), STAT (4), MODEL (2) | repositório, cadernos, designs, runner, análises, figuras |
| Relatório | REV (4), FORM (2), RELAT (6) | relatório ACM |
| Professor | APRES (4), OPIN (10) | apresentação final; complexidade, originalidade e organização |

Antes da entrega da E3:
- `make` numa cópia limpa do repositório reproduz figuras, tabelas, macros e o PDF do relatório;
- toda figura do relatório e dos slides passou pela checklist da skill `figures`;
- `notebook/ai-log.md` não tem validação humana pendente;
- toda hipótese registrada no caderno tem desfecho (refutada ou sobrevivente) no relatório.
