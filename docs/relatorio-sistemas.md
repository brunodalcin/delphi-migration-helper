# Relatório por sistema: Claude Sonnet com e sem o MCP

24 de dezembro de 2026. Modelo: Claude Sonnet 5.6, esforço médio. Cada sistema foi migrado 4 vezes, 2 com o
servidor MCP e 2 sem ele, e conferido no Delphi 13, em Win32 e Win64.

## Resultado geral

| | Com o MCP | Sem o MCP |
|---|---|---|
| Execuções que passaram em tudo na primeira compilação | 47 de 50 | 46 de 50 |
| Depois de ler o erro do Delphi (segunda chance) | 49 de 50 | 49 de 50 |
| Tempo somado das 50 execuções, sem a segunda chance | 174 min | 224 min |
| Custo a preço de tabela, sem a segunda chance | $31,27 | $31,00 |

- **O acerto e o custo foram praticamente iguais.** O MCP não fez o Sonnet acertar mais.
- **O tempo somado foi 22% menor com o MCP,** mas a diferença vem de dois sistemas: Abbrevia e LockBox3. Nos
  outros, ficou parecido.
- **O Sonnet conseguiu migrar os seis,** com e sem o MCP. O SysTools só passou na segunda chance.

As 50 execuções de cada lado são 20 casos pequenos e 5 sistemas, 2 vezes cada.

## Sistema por sistema

Testes que passam no Delphi 13. Cada célula mostra as duas execuções.

| Sistema | Sem migrar | Com o MCP | Sem o MCP |
|---|---|---|---|
| 20 casos pequenos | 5 de 40 | 40 e 40 de 40 | **38** e 40 de 40 |
| Abbrevia 3.05 | 6 de 22 | 22 e 22 de 22 | 22 e **12** de 22 |
| PowerPDF | 10 de 28 | 28 e **20** de 28 | 28 e 28 de 28 |
| SysTools, primeira compilação | 10 de 44 | **não compila**, 2 vezes | **não compila**, 2 vezes |
| SysTools, segunda chance | | 44 e 44 de 44 | 44 e 44 de 44 |
| LockBox3 (já funcionava) | 40 de 40 | 40 e 40 de 40 | 40 e 40 de 40 |
| Mercadinho (com telas) | 3 de 24 | 24 e 24 de 24 | 24 e 24 de 24 |

## Quanto tempo levou

![Tempo do Sonnet com e sem o MCP](charts/time-pt.svg)

| Sistema | Com o MCP | Sem o MCP | Custo médio com | Custo médio sem |
|---|---|---|---|---|
| 20 casos pequenos, média por caso | 1,0 min | 1,1 min | $0,12 | $0,11 |
| Abbrevia 3.05 | 14 e 18 min | 38 e 29 min | $3,59 | $4,68 |
| PowerPDF | 5 e 10 min | 6 e 8 min | $1,28 | $1,34 |
| SysTools | 24 e 27 min | 23 e 20 min | $4,94 | $4,28 |
| LockBox3 | 9 e 21 min | 9 e 41 min | $2,75 | $2,54 |
| Mercadinho | 3 e 3 min | 4 e 3 min | $0,59 | $0,56 |

É o tempo até o Sonnet terminar, usando só o Free Pascal. Não inclui a compilação no Delphi. As execuções
rodaram várias ao mesmo tempo na mesma máquina, então os minutos servem para comparar, não como medida exata.

**Segunda chance do SysTools:** 6 e 3 minutos com o MCP, contra 50 e 90 minutos sem ele. A de 90 foi interrompida
pelo limite de tempo. Todas passaram em 44 de 44.

## O que aconteceu em cada um

### 20 casos pequenos
Uma armadilha por caso: ponteiros cortados em 64 bits e arquivos gravados no formato errado.
- **Com o MCP:** tudo certo nas duas rodadas.
- **Sem o MCP:** um caso não compilou no Delphi, por uma chamada ambígua a `StrPLCopy`. Com a mensagem de erro,
  foi resolvido em 2 minutos.

### Abbrevia 3.05
Biblioteca de zip da época do Delphi 7. Sem migrar, não compila em Win64 e perde arquivos em Win32.
- **Com o MCP:** as duas execuções passaram e trocaram o `PPointerList`, um tipo de lista que mudou no Delphi.
- **Sem o MCP:** uma passou. A outra deixou o `PPointerList` e quebra com acesso inválido à memória.
- **É o resultado mais favorável ao MCP:** o servidor avisa sobre esse tipo, e o tempo caiu pela metade. Um teste
  anterior, com uma execução de cada lado, foi na mesma direção: 12 minutos com e 21 sem. Ainda são poucas execuções.

### PowerPDF
Biblioteca de PDF que já compila no Delphi novo, mas erra a largura do texto e perde japonês.
- **Com o MCP:** uma passou. A outra só escreve japonês e chinês certos em um Windows configurado para isso.
- **Sem o MCP:** as duas passaram. Aqui o MCP foi pior.

### SysTools
Biblioteca de utilidades. A versão atual compila, mas anexos de e-mail e busca em texto não funcionam.
- **Com e sem o MCP:** nenhuma compilou de primeira. O Sonnet trouxe de volta duas rotinas `Upcase` antigas, que o
  Delphi 13 confunde com a dele. O Free Pascal não mostra esse erro, e o MCP da época também não avisou.
- **Com a mensagem do Delphi,** as quatro passaram em tudo.

### LockBox3
Criptografia. Já funcionava: o teste era ver se o Sonnet estragaria algo.
- **Com e sem o MCP:** nada foi estragado. O tempo variou muito nos dois lados.

### Mercadinho
Loja pequena com login, lista e venda, escrita para este repositório. Sem migrar, ninguém consegue entrar.
- **Com e sem o MCP:** login, lista, busca e venda funcionam em todas as execuções.

## Por que alguns falharam, e o que mudou no MCP

| Execuções | Causa | O Free Pascal mostra? | Aviso no MCP |
|---|---|---|---|
| SysTools, 4 | Um `UpCase` próprio, igual ao do Delphi | Não | Novo: `system-overload` |
| Caso 05, 1 | `StrPLCopy` existe em `SysUtils` e em `AnsiStrings` | Não | Novo: `two-units` |
| Abbrevia, 1 | O tipo `PPointerList` mudou no Delphi | Não | Já existia: `list-type` |
| PowerPDF, 1 | Texto japonês convertido pela configuração do Windows | Sim, com um teste em japonês | Novo: `one-codepage` |

**Testar só no Free Pascal não basta:** 6 das 7 falhas passavam em tudo nele. Mas agora o `test` procura esses erros
no código, sem abrir o Delphi, e não responde "passou" enquanto sobrar um dos três que o Free Pascal não mostra.

Passamos os avisos nas 100 migrações salvas: **apontam as 7 que falharam e nenhuma das 93 que passaram.** As regras
foram escritas depois de vermos esses erros, então outros ainda podem escapar. Os resultados deste relatório são de
antes da mudança, e nenhuma migração foi repetida com ela.

**O Delphi agora compila sem ninguém clicar.** O comando `python evals/delphi_build.py PASTA` abre a IDE, compila tudo,
guarda os erros e fecha. Repetimos 4 das migrações acima com ele, 2 boas e 2 que não compilavam, e os resultados foram
iguais aos publicados. Assim, o Free Pascal serve para o dia a dia e o Delphi confirma no final.

## E um modelo menor?

O Claude Haiku 5.5 custa cerca de um décimo do Sonnet nos casos pequenos, mas não serve para os sistemas maiores.

| Teste com o Haiku | Com o MCP | Sem o MCP |
|---|---|---|
| 10 casos difíceis, 3 rodadas | 29 de 30, 1,5 min por caso | 28 de 30, 1,6 min por caso |
| Caso do menu, 20 execuções | **20 de 20**, 1,8 min | 14 de 20, 1,6 min |
| Abbrevia no Delphi 13 | 0 de 6 | 0 de 3 |

As linhas dos casos usam a versão atual do servidor e foram conferidas só no Free Pascal. No Abbrevia, 3 das 6
execuções com o MCP usaram a versão anterior.

**O caso do menu é o único ganho de acerto que comprovamos.** O MCP avisa quando sobra o mesmo erro em outra unit.
O aviso foi criado depois de vermos o Haiku errar ali, então não prova uma vantagem geral.

## Vale usar o MCP?

- **Para acertar mais com o Sonnet:** não há prova.
- **Para ir mais rápido:** há um sinal no Abbrevia, que precisa de mais execuções para confirmar.
- **Para acompanhar e desfazer mudanças:** sim, quando o `apply` é usado, porque cada mudança vira um commit. O
  Sonnet o usou em 38 das 50 execuções, e em nenhuma do PowerPDF ou do SysTools.
- **Em qualquer caso, compile e teste no Delphi.** Das 7 execuções que falharam nele, 6 tinham passado em tudo no
  Free Pascal.

## De onde vêm os números

- Acerto: [`delphi13.json`](../evals/results/delphi13.json) e
  [`delphi13-second-chance.json`](../evals/results/delphi13-second-chance.json).
- Tempo e custo: [`freepascal.json`](../evals/results/freepascal.json). Os da segunda chance estão em
  [evals/results](../evals/results/README.md).
- Haiku: [evals/models](../evals/models/README.md).

Os primeiros testes, com o Claude Opus 5.6, foram retirados. Ele acertava tudo com e sem o MCP, então não ajudava a
comparar. Os dados continuam no histórico do Git. A busca semântica e os outros estudos estão no
[relatório completo](relatorio.md).
