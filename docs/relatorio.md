# Relatório: RAG ajuda o Claude a migrar código Delphi?

Dezembro de 2026. Estudo feito com Claude Opus 5.6, Free Pascal 3.2.2 e Delphi 13 Community Edition.

## Resumo

- **Não encontramos ganho com busca semântica (RAG com embeddings).** A busca
  por palavras, com termos sugeridos pelo Claude, foi bem melhor. Por isso, a semântica ficou
  fora da ferramenta.
- **O Claude sozinho resolveu os 20 casos de migração** que criamos, inclusive os que exigiam
  descobrir regras escondidas na documentação do sistema.
- **O que construímos foi um servidor MCP** que organiza a migração: aponta riscos, busca regras
  no projeto, pede aprovação, testa e desfaz. Ele já completou uma migração em uma sessão real.
- **As 20 soluções de referência passam no Delphi 13,** em 32 e 64 bits.
- **Em uma biblioteca real, deu empate.** O Claude migrou o núcleo do Abbrevia 3.05 com e sem o
  servidor, e os dois resultados passaram em 22 de 22 verificações, também no Delphi 13.
- **Um sistema pequeno com telas foi migrado com o servidor** e passou em 24 de 24 testes no Delphi 13.
  O original, que também compila, passa em 3. Os detalhes estão em [demo](../demo/README.md).
- **Ainda não provamos** que o servidor faz o Claude migrar melhor, nem que isso vale para sistemas
  grandes, com muitas telas e banco de dados.

## O que está sendo feito

O `delphi-migration-helper` ajuda o Claude Code a levar código do Delphi 7 a 2007 para o Delphi 12.
MCP é o protocolo que permite ao Claude usar ferramentas externas. O servidor oferece seis:

| Ferramenta | Função |
|---|---|
| `analyze` | Aponta linhas que podem quebrar, units relacionadas e onde cada rotina é usada |
| `search` | Procura regras nos documentos e no código do projeto |
| `propose` | Prepara a mudança e mostra o diff, sem alterar nada |
| `apply` | Aplica a mudança aprovada em uma branch separada |
| `test` | Compila e testa em 32 e 64 bits, e mostra só os avisos novos |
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

## Validação no Delphi 13

Rodamos os 20 casos no Delphi 13 Community Edition (compilador 37.0), em 23/12/2026:

| Código | Win32 | Win64 |
|---|---|---|
| Migrado (soluções de referência) | 20 de 20 | 20 de 20 |
| Antigo, sem mudança | 5 de 20 | 0 de 20, com 1 que não compila |

- **O Free Pascal foi um bom substituto nestes casos:** os mesmos casos passaram e falharam nos dois
  compiladores.
- **O Delphi não avisou do perigo.** O código antigo compilou em 64 bits com 0 erros e 0 avisos, nas
  opções deste projeto, e nenhum caso funcionou. Compilar não basta como prova.

O que rodou aqui foram as soluções de referência. As respostas que o Claude deu nas etapas 1 e 2
foram conferidas só no Free Pascal. Os resultados estão em [delphi/results](../delphi/results).

## Teste de estresse da análise

Escrevemos 45 trechos novos: 28 com armadilha e 17 seguros, mas parecidos. O Free Pascal provou cada
um. Eles foram congelados em um commit antes de a análise rodar neles. Depois, um segundo conjunto,
com 14 armadilhas e 8 trechos seguros, foi congelado antes de mudarmos qualquer regra.

![Teste de estresse](charts/stress.svg)

| Conjunto | Armadilhas achadas antes | Depois | Alarmes falsos antes | Depois |
|---|---|---|---|---|
| Usado para melhorar as regras | 10 de 28 | 28 de 28 | 6 de 17 | 3 de 17 |
| Reservado, medido uma vez | 3 de 14 | 10 de 14 | 4 de 8 | 3 de 8 |

- **O número confiável é o do conjunto reservado.** Mesmo ele é otimista, porque o mesmo autor
  escreveu as regras e os dois conjuntos.
- **A melhora veio de olhar o tipo declarado das variáveis**, e não só o texto da linha.
- **As 4 falhas ficaram sem correção de propósito.** Corrigi-las agora estragaria a medida.
- **O relatório por módulo acertou 300 de 300** em um sistema gerado. Na primeira vez foram 275: um
  módulo com dois problemas ao mesmo tempo podia receber um estado ou outro, conforme a ordem.

## Uma biblioteca real: Abbrevia 3.05

O Claude migrou o núcleo do Abbrevia, da época do Delphi 7, uma vez com o MCP e outra sem. As regras
e o teste oculto tiveram commit antes da primeira execução.

![Piloto do Abbrevia](charts/abbrevia.svg)

- **Empate:** os dois lados passaram em 22 de 22 verificações. Sem migrar, no Free Pascal, é 0 de 22.
- **O MCP não aumentou o acerto.** O que mudou foi o rastro: 14 commits pequenos, contra
  um único commit grande.
- **O teste bateu no teto,** então ele não consegue separar os dois lados.
- **Uma execução de cada lado mostra que a tarefa é possível,** e não qual jeito é melhor.
- **O Delphi 13 confirmou:** as duas versões compilaram na primeira tentativa e passaram em 22 de 22.
- **Sem migrar, o Abbrevia engana:** no Delphi 13 ele compila em Win32, só com avisos de função
  obsoleta, e grava zips com 2 dos 5 arquivos. Em Win64 ele não compila.
- **A causa provável é o `PPointerList`,** que virou um array dinâmico. O Claude achou essa armadilha
  nas duas sessões. A nossa análise não a conhecia; a regra foi criada depois do piloto.

Detalhes em [evals/abbrevia](../evals/abbrevia/README.md).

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

- **Nos 20 casos, só as soluções de referência rodaram no Delphi.** Do que o Claude escreveu, só o
  Abbrevia rodou lá. Tudo foi na versão 13; a 12 não foi testada.
- **Os casos são sintéticos e pequenos,** criados por um modelo Claude e resolvidos por outro. Isso
  pode favorecer o Claude.
- **Houve uma execução por caso,** e uma de cada lado no Abbrevia. Não sabemos quanto o resultado varia.
- **O isolamento dependeu de instrução.** Conferimos os registros e não achamos acesso aos testes.
- **As 24 de 24 armadilhas apontadas por `analyze` não medem precisão.** As regras foram escritas
  por quem conhecia os casos e ajustadas depois de duas falhas.
- **Telas** só foram avaliadas em um sistema pequeno, que nós mesmos escrevemos.
- **BDE, FireDAC e componentes de terceiros** não foram avaliados.

Acertar 20 de 20 não significa que migrar um sistema real dessa forma seja seguro.

## Próximos passos

1. **Migrar um projeto com telas** que não escrevemos e testar no Delphi 13.
2. **Comparar com e sem o servidor em algo mais difícil,** com pelo menos 3 execuções de cada lado. O
   Abbrevia foi resolvido por completo pelos dois, então não separa um do outro.
3. **Medir se a lista de usos e os avisos novos ajudam** em uma migração. Eles foram criados depois do
   piloto e ainda não passaram por uma comparação.

## Como reproduzir

```
python evals/check_all.py
```

Ele roda todas as checagens e precisa do Python, do Git e do Free Pascal. As instruções para a busca semântica estão no [README](../README.md). As decisões e critérios, na
ordem em que foram tomados, estão na [especificação](especificacao.md).
