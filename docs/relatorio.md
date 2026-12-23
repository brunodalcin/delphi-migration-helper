# Relatório: RAG ajuda o Claude a migrar código Delphi?

Dezembro de 2026. Estudo feito com Claude Opus 5.6 e Free Pascal 3.2.2.

## Resumo

- **Não encontramos ganho com busca semântica (RAG com embeddings).** A busca
  por palavras, com termos sugeridos pelo Claude, foi bem melhor. Por isso, a semântica ficou
  fora da ferramenta.
- **O Claude sozinho resolveu os 20 casos de migração** que criamos, inclusive os que exigiam
  descobrir regras escondidas na documentação do sistema.
- **O que construímos foi um servidor MCP** que organiza a migração: aponta riscos, busca regras
  no projeto, pede aprovação, testa e desfaz. Ele já completou uma migração em uma sessão real.
- **Ainda não provamos** que o servidor faz o Claude migrar melhor, nem que o resultado funciona
  no Delphi 12.

## O que está sendo feito

O `delphi-migration-mcp` ajuda o Claude Code a levar código do Delphi 7 a 2007 para o Delphi 12.
MCP é o protocolo que permite ao Claude usar ferramentas externas. O servidor oferece seis:

| Ferramenta | Função |
|---|---|
| `analyze` | Aponta linhas que podem quebrar e as units relacionadas |
| `search` | Procura regras nos documentos e no código do projeto |
| `propose` | Prepara a mudança e mostra o diff, sem alterar nada |
| `apply` | Aplica a mudança aprovada em uma branch separada |
| `test` | Compila e testa em 32 e 64 bits |
| `undo` | Desfaz uma mudança específica |

O Claude entende o código e escreve a correção. O servidor fornece informação e controle.

## Por que este problema

Muitos sistemas antigos em Delphi continuam em uso. Duas mudanças da linguagem tornam a
atualização arriscada:

- **Unicode, no Delphi 2009:** cada caractere de uma `string` passou de 1 para 2 bytes.
- **64 bits, no Delphi XE2:** um endereço de memória não cabe mais em um `Integer`.

O perigo é que o código antigo muitas vezes **compila sem erro e falha depois**. Nos 10 casos
simples deste estudo, todos compilam no modo novo e todos dão resultado errado em 64 bits: arquivos com
bytes trocados, memória sobrescrita ou endereços cortados. Por isso, aqui "certo" significa
compilar e passar em um teste de comportamento.

## A pergunta sobre o RAG

RAG é buscar informação relevante e entregá-la ao modelo antes de ele responder. A ideia inicial
era indexar regras de migração do Delphi e medir se o Claude acertaria mais com elas.

Avançamos em três etapas, cada uma decidida pelo resultado da anterior.

### 1. O Claude já sabe migrar?

Criamos 10 casos curtos, com o formato a preservar descrito no enunciado. **O Claude acertou
10 de 10**, sem ajuda. Regras gerais de Delphi não acrescentariam nada nesses casos.

### 2. E quando a regra está escondida no sistema?

Montamos um sistema de loja fictício, com 40 units e 18 documentos, alguns desatualizados. O
Claude recebia só o nome da unit. Ele precisava descobrir, por exemplo, que a balança só lê
Windows-1252 ou que outro programa ainda em Delphi 7 lê o mesmo arquivo.

**O Claude acertou 10 de 10 de novo** e encontrou o documento decisivo em todos os casos. O
sistema inteiro tem cerca de 36 KB, então ele pôde simplesmente ler tudo: em 9 dos 10 casos leu
os 18 documentos. A média foi de 63 mil tokens por caso, contra 56 mil nos casos curtos.

### 3. E em uma base grande demais para ler inteira?

Medimos só a busca, sem o Claude migrar nada. Para cada uma de 20 units, havia um documento
decisivo entre 3.000 outros. A tabela mostra quantas vezes ele ficou entre os 10 primeiros:

| Busca | Documento usa as palavras do código | Documento usa outras palavras |
|---|---|---|
| Por palavras | 20/20 | 0/20 |
| Semântica | 8/20 | 1/20 |
| As duas combinadas | 14/20 | 1/20 |
| **Por palavras, com sinônimos do Claude** | **20/20** | **11/20** |

O critério foi escrito antes da medição: a busca semântica só entraria se achasse pelo menos 4
documentos a mais na segunda coluna, sem perder mais de 1 na primeira. **Ela não cumpriu nenhuma
das duas condições.**

O zero da primeira linha não é um achado: esses textos foram escritos de propósito sem as
palavras do código. Por isso acrescentamos a última linha antes de medir a semântica. Os
sinônimos vieram de um Claude que viu só o código, nunca os documentos.

## Como o RAG está hoje

- **Embeddings:** fora da ferramenta. O código da comparação continua em `evals/retrieval`.
- **Recuperação de informação:** continua. O Claude escolhe os termos, `search` devolve trechos do
  projeto, e ele os usa na migração. É uma busca por palavras conduzida pelo modelo.
- **Treino de um modelo de busca:** não foi feito. O critério para continuar não foi atingido.

A conclusão vale para este teste: um modelo pequeno, sem treino, consultado com nomes de código.
Um modelo maior ou treinado pode ir melhor.

## O que mais encontramos

- **Procurar além da unit é essencial.** No caso do menu, corrigir só a unit pedida não resolve:
  outras duas também cortam o endereço guardado em `Tag`.
- **Preservar o formato antigo nem sempre é certo.** Em um caso, a documentação exige que o
  programa migrado passe a usar o protocolo novo.
- **O Claude achou defeitos no nosso material,** inclusive um erro que também estava em uma
  solução de referência. Ela foi corrigida.
- **A aprovação foi o ponto fraco no uso real.** O app não exibiu a pergunta feita pelo servidor, e
  nada foi alterado. Na segunda tentativa, a aprovação ficou com o app, e a migração foi concluída.
  Nesse modo, uma regra de "sempre permitir" elimina a confirmação.

## Limites

- **Nada foi testado no Delphi 12.** O Free Pascal é uma aproximação, com bibliotecas diferentes.
- **Os casos são sintéticos e pequenos,** criados por um modelo Claude e resolvidos por outro. Isso
  pode favorecer o Claude.
- **Houve uma execução por caso.** Não sabemos quanto o resultado varia.
- **O isolamento dependeu de instrução.** Conferimos os registros e não achamos acesso aos testes.
- **As 24 de 24 armadilhas apontadas por `analyze` não medem precisão.** As regras foram escritas
  por quem conhecia os casos e ajustadas depois de duas falhas.
- **Telas, BDE, FireDAC e componentes de terceiros** não foram avaliados.

Acertar 20 de 20 não significa que migrar um sistema real dessa forma seja seguro.

## Próximos passos

1. **Validar no Delphi Community Edition** (hoje na versão 13), começando pelos 20 casos, com este
   [roteiro](validacao-delphi.md). É o que mais pode mudar
   as conclusões.
2. **Usar um projeto aberto real,** com telas e código que não escrevemos.
3. **Comparar o Claude com e sem o servidor,** com várias execuções por caso, medindo acertos,
   custo e mudanças indevidas.

## Como reproduzir

```
python evals/validate.py
python evals/validate.py --set hard
python evals/analyzer_check.py
python evals/retrieval/search.py
```

Os três primeiros usam os casos de migração; os dois `validate.py` precisam do Free Pascal. As
instruções para a busca semântica estão no [README](../README.md). As decisões e critérios, na
ordem em que foram tomados, estão na [especificação](especificacao.md).
