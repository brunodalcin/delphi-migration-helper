# Especificacao

- **Origem e destino:** Delphi 7 a 2007 para Delphi 12 (Community Edition).
  Desde agosto de 2026 a edicao gratuita e a 13; a validacao usa a versao disponivel.
- **Cobre:** Unicode e 64 bits. BDE/FireDAC e componentes de terceiros: so avisa.
- **Fluxo:** analisa, busca a regra, mostra o diff, usuario aprova, aplica, testa.
- **Seguranca:** branch Git separada; se falhar, desfaz so aquela mudanca.
- **Certo:** compila e passa no teste de comportamento. Sem teste ou regra: "revisar a mao".
- **Regras da analise:** proprias, com fonte e versao em que a quebra surgiu.
- **Busca:** por palavras, com termos escolhidos pelo Claude. Sem embeddings (ver resultado).

## Experimento

- Tres cenarios: Claude sozinho; com analisador; com analisador e RAG.
- Tres niveis fixados antes de rodar: armadilha isolada; varias na mesma unit; entre units.
- Mesmo modelo, instrucoes e erros de compilador; varias repeticoes por caso.
- O modelo trabalha em uma copia isolada, sem acesso a `evals/hidden`.
- Diffs aceitos automaticamente durante o experimento.
- Todos os niveis sao publicados. Empate significa "nestes casos o RAG nao foi necessario",
  nao "a migracao e segura".

## Registro

- **Sondagem 1 (23/12/2026):** Claude Opus 5.6 sozinho resolveu 10/10 no conjunto `pilot`,
  uma execucao por caso.
- **Mudanca:** o RAG passa a indexar tambem o projeto legado (codigo, documentos, leiautes),
  porque regras gerais de Delphi o modelo ja conhece.
- **Conjunto `hard`:** criado e validado antes de qualquer execucao com modelo. Nao sera
  alterado depois de ver resultados, salvo erro comprovado no caso, registrado aqui.
- **Sondagem 2 (23/12/2026):** Claude Opus 5.6 sozinho resolveu 10/10 no conjunto `hard`,
  uma execucao por caso, media de 63 mil tokens (56 mil no `pilot`). Achou o documento
  decisivo em todos; em 9 dos 10 leu os 18 documentos. O sistema tem so 36 KB: o conjunto
  testa descoberta de regras, mas nao testa escala.

## Rodada final: busca em escala (criterio fixado antes de medir)

- **Pergunta:** em uma base grande demais para ler inteira, a busca semantica acha a regra
  decisiva que a busca por palavras perde?
- **Base:** 20 regras, cada uma com um documento no vocabulario do codigo (`same`) e outro
  com vocabulario diferente (`different`), entre 3.000 documentos de distracao.
- **Consulta:** as palavras do codigo da unit, iguais para todos os metodos.
- **Metodos:** BM25 com radical simples; embeddings multilingues locais; hibrido (RRF).
- **Medida:** recall@10 do documento decisivo.
- **Seguir com o RAG** so se semantica ou hibrido superar o BM25 em pelo menos 20 pontos
  (4 de 20) em `different` e nao perder mais de 1 de 20 em `same`.
- **Caso contrario:** encerrar a hipotese e manter o repositorio como benchmark.
- **Adendo, antes de medir a busca semantica:** o BM25 deu 20/20 em `same` e 0/20 em
  `different`. O zero vem da construcao: os textos foram escritos sem as palavras do codigo.
  Por isso entra um metodo mais forte: BM25 com sinonimos sugeridos por um Claude que ve so
  o codigo. Semantica ou hibrido tambem precisa supera-lo em 4 de 20 em `different`.
- **Limite:** textos sinteticos, escritos por um modelo Claude. Passar aqui so autoriza
  testar com o Claude, que tambem pode pesquisar com sinonimos. Nao prova ganho final.

### Resultado (23/12/2026)

| recall@10 | `same` | `different` |
|---|---|---|
| BM25 | 20/20 | 0/20 |
| Semantica | 8/20 | 1/20 |
| Hibrido | 14/20 | 1/20 |
| BM25 com sinonimos do Claude | 20/20 | 11/20 |
| Semantica com sinonimos (exploratorio) | 14/20 | 2/20 |
| Hibrido com sinonimos (exploratorio) | 18/20 | 7/20 |

**Criterio nao atendido:** semantica e hibrido ficaram abaixo do BM25 com sinonimos nos dois
conjuntos e perderam mais de 1 de 20 em `same`. A busca
semantica nao entra no MCP; a busca por palavras, com termos escolhidos pelo Claude, entra.

Limites: um unico modelo pequeno (paraphrase-multilingual-MiniLM-L12-v2), sem ajuste;
consultas feitas de palavras do codigo; textos sinteticos; sinonimos de uma so execucao.
Um modelo maior ou treinado pode ir melhor.

## Etapas

1. Piloto no Free Pascal. **Feito.**
2. Decisao sobre a busca semantica. **Feito: nao entra.**
3. MCP: analisar, buscar por palavras, propor diff, aplicar com aprovacao, testar, desfazer.
   **Feito no Free Pascal,** com uma migracao completa em sessao real do Claude Code.
4. Medir de novo os casos com o MCP, sem supor ganho.
5. Validacao no Delphi: 20 casos (`docs/validacao-delphi.md`), **feito no Delphi 13**; mini sistema com telas (`demo`)
   **feito**, 24 de 24.
6. Relatorio por modulo na linha de comando. **Feito** (`report.py`), testado no sistema de exemplo.
7. Teste de estresse: sistemas gerados, com armadilhas em lugares conhecidos. **Feito** (`evals/stress`).
8. Abbrevia 3.05 (Delphi 7): migrar com e sem o MCP e comparar. **Piloto feito** (`evals/abbrevia`):
   empate, 22 de 22 dos dois lados, tambem no Delphi 13, uma execucao de cada.
   Sonnet 5.6 e Haiku 5.5, nos casos dificeis e no Abbrevia: **feito** (`evals/models`), sem ganho claro.
   O aviso `risks_left`, criado depois, resolveu o caso h04 (20/20) e empatou no conjunto.
9. Publicacao no GitHub: licenca MIT e testes automaticos **prontos**; **publicado**. Demonstracao com telas **feita**
   (`demo`).
