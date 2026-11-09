---
name: lab-notebook
description: Padrão do caderno de laboratório (notebook/labbook.qmd) e do registro de uso de IA (notebook/ai-log.md) do trigdct-bench — estrutura, modelo de entrada, hipóteses antes dos dados, registro de decisões, falhas e sessões do Claude Code. Use sempre que for registrar uma decisão, um plano de campanha, um resultado, um problema ou uma mudança de método, ao começar ou terminar uma campanha, e ao fim de toda sessão em que o Claude alterou arquivos do projeto.
---

# Caderno de laboratório

O caderno é o que torna as conclusões auditáveis (critério LIT e seção 5.2 da especificação): registra o que se
esperava antes de medir, o que foi feito, o que saiu e como foi interpretado.

## Arquivo e estrutura
- Um único caderno, `notebook/labbook.qmd`, com o diário em `notebook/days/`: uma pasta por dia,
  `AAAA-MM-DD/`, e dentro dela um arquivo por entrada, `NN_<assunto>.qmd` (NN = 01, 02, … na ordem do dia;
  assunto em inglês, minúsculas e hífens). Texto puro, versionado, renderizado só para leitura.
- Uma entrada trata de um único tema. Decisões independentes tomadas juntas viram entradas separadas.
- Seções fixas do `labbook.qmd`, nesta ordem:
  - `# Convenções`: aponta para o CLAUDE.md e diz onde ficam dados, análises e figuras;
  - `# Comandos`: preparação do ambiente e alvos do make usados no dia a dia;
  - `# Diário`: para cada dia, em ordem cronológica, um `## AAAA-MM-DD` seguido de uma linha
    `{{< include days/AAAA-MM-DD/NN_<assunto>.qmd >}}` por entrada, separadas por linha em branco.
- Arquivo de entrada: começa com `### <título curto>`. Ao criar uma entrada, acrescentar a linha de include no
  `labbook.qmd`. Referências a outra entrada usam o nome do arquivo (`08_c-code.qmd`); ao excluir uma entrada,
  as do dia são renumeradas e os includes e as referências, corrigidos.
- Uma entrada pertence ao dia em que o trabalho foi feito; dias passados não recebem entradas novas.

## Modelo de entrada
```markdown
### <título>
- **Autor:** <nome> | Claude Code (<modelo>), a revisar por <nome> (depois da revisão: revisado por <nome>)
- **Tipo:** plano | execução | análise | decisão | problema
- **Tags:** <campanha>, <tema>

**Contexto.** Por que isto está sendo feito.

**Hipóteses e previsões.** Só em entradas de plano, escritas antes dos dados: o que se espera e o que
refutaria a hipótese.

**Plano de análise.** Só em entradas de plano: estatísticas, comparações e figuras.

**O que foi feito.** Comandos, commit (hash curto), links relativos para `data/raw/<campanha>/` e
`analysis/<campanha>.qmd`.

**Esperado × obtido.**

**Interpretação.** Leitura dos resultados. O que for formulado depois de ver os dados vai em **Pós-hoc.**

**Próximos passos.**
- [ ] ...
```

Campos sem conteúdo naquele tipo de entrada são omitidos.

## Regras
- Toda campanha tem pelo menos duas entradas: plano, antes de gerar o design, e análise, depois dos dados. A
  entrada de plano não é editada depois que os dados existem; correções vão numa entrada nova.
- Toda decisão de método (fator, nível, métrica, ferramenta, regra) vira entrada do tipo decisão, com o porquê.
- Tentativas que falharam e resultados ambíguos são registrados como os demais, em entradas do tipo problema
  (alimentam o critério DIFF da E2).
- Links para dados, análises e commits são sempre relativos ao caderno.

## Registro de uso de IA
`notebook/ai-log.md` tem uma entrada por sessão do Claude Code que alterou o projeto, escrita pelo Claude ao fim
da sessão:
```markdown
## AAAA-MM-DD — sessão <8 primeiros caracteres do id>
- **Agente:** Claude Code, modelo <id do modelo>
- **Modo:** passo a passo (cada ação aprovada pelo usuário) | autônomo
- **Dados fornecidos:** ...
- **Tarefas:** ...
- **Arquivos criados ou alterados:** ...
- **Critério de aceitação:** ...
- **Validação humana:** pendente | <quem>, <data>, <como verificou>
- **Transcrição:** `.claude/sessions/<id>.jsonl`
```

A validação humana fica "pendente" até um membro do grupo preenchê-la. Esse arquivo alimenta a seção de uso de
IA do relatório e dos slides (os seis itens da seção 5.3 da especificação).
