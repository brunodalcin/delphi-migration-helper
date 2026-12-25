# Specification

- **From and to:** Delphi 7 to 2007, to Delphi 12 (Community Edition).
  Since August 2026 the free edition is 13; the validation uses the version available.
- **Covers:** Unicode and 64-bit. The BDE: a warning only. Third-party components: not covered.
- **Flow:** analyses, looks up the rule, shows the diff, the user approves, applies, tests.
- **Safety:** separate Git branch; if something fails, only that change is undone.
- **Correct:** it compiles and passes the behaviour test. Without a test or a rule: "review by hand".
- **Analysis rules:** our own, with a source and the version in which the break appeared.
- **Search:** by words, with terms chosen by Claude. No embeddings (see the result).

## Experiment

- Three scenarios: Claude alone; with the analyzer; with the analyzer and RAG.
- Three levels fixed before running: an isolated trap; several in the same unit; across units.
- Same model, instructions and compiler errors; several repetitions per case.
- The model works in an isolated copy, without access to `evals/hidden`.
- Diffs are accepted automatically during the experiment.
- All levels are published. A tie means "in these cases RAG was not needed",
  not "the migration is safe".

## Log

- **Probe 1 (23 December 2026):** Claude Opus 5.6 alone solved 10/10 in the `pilot` set,
  one run per case.
- **Change:** RAG now also indexes the legacy project (code, documents, file layouts),
  because the model already knows the general Delphi rules.
- **`hard` set:** created and validated before any run with a model. It will not be
  changed after seeing results, except for a proven error in a case, recorded here.
- **Probe 2 (23 December 2026):** Claude Opus 5.6 alone solved 10/10 in the `hard` set,
  one run per case, 63 thousand tokens on average (56 thousand in `pilot`). It found the
  decisive document in all of them; in 9 of the 10 it read all 18 documents. The system is only
  36 KB: the set tests the discovery of rules, but does not test scale.

## Final round: search at scale (criterion fixed before measuring)

- **Question:** in a base too large to read whole, does semantic search find the decisive
  rule that word search misses?
- **Base:** 20 rules, each with one document in the vocabulary of the code (`same`) and another
  with a different vocabulary (`different`), among 3,000 distractor documents.
- **Query:** the words of the unit's code, the same for all methods.
- **Methods:** BM25 with simple stemming; local multilingual embeddings; hybrid (RRF).
- **Measure:** recall@10 of the decisive document.
- **Go on with RAG** only if semantic or hybrid beats BM25 by at least 20 points
  (4 of 20) in `different` and loses no more than 1 of 20 in `same`.
- **Otherwise:** close the hypothesis and keep the repository as a benchmark.
- **Addendum, before measuring semantic search:** BM25 scored 20/20 in `same` and 0/20 in
  `different`. The zero comes from the construction: the texts were written without the words of the
  code. So a stronger method was added: BM25 with synonyms suggested by a Claude that sees only
  the code. Semantic or hybrid must also beat it by 4 of 20 in `different`.
- **Limit:** synthetic texts, written by a Claude model. Passing here only authorises
  a test with Claude, which can also search with synonyms. It does not prove a final gain.

### Result (23 December 2026)

| recall@10 | `same` | `different` |
|---|---|---|
| BM25 | 20/20 | 0/20 |
| Semantic | 8/20 | 1/20 |
| Hybrid | 14/20 | 1/20 |
| BM25 with Claude's synonyms | 20/20 | 11/20 |
| Semantic with synonyms (exploratory) | 14/20 | 2/20 |
| Hybrid with synonyms (exploratory) | 18/20 | 7/20 |

**Criterion not met:** semantic and hybrid were below BM25 with synonyms in both
sets and lost more than 1 of 20 in `same`. Semantic search
does not go into the MCP; word search, with terms chosen by Claude, does.

Limits: a single small model (paraphrase-multilingual-MiniLM-L12-v2), with no tuning;
queries made of words from the code; synthetic texts; synonyms from a single run.
A larger or trained model may do better.

## Stages

1. Pilot in Free Pascal. **Done.**
2. Decision on semantic search. **Done: it stays out.**
3. MCP: analyse, search by words, propose a diff, apply with approval, test, undo.
   **Done in Free Pascal,** with a complete migration in a real Claude Code session.
4. Measure the cases again with the MCP, without assuming a gain.
5. Validation in Delphi: 20 cases (`docs/delphi-validation.md`), **done in Delphi 13**; small system with screens (`demo`)
   **done**, 24 of 24.
6. Report by module on the command line. **Done** (`report.py`), tested on the sample system.
7. Stress test: generated systems, with traps in known places. **Done** (`evals/stress`).
8. Abbrevia 3.05 (Delphi 7): migrate with and without the MCP and compare. **Pilot done** (`evals/abbrevia`):
   a tie, 22 of 22 on both sides, also in Delphi 13, one run each.
   Sonnet 5.6 and Haiku 5.5, on the hard cases and on Abbrevia: **done** (`evals/models`), with no clear gain.
   The `risks_left` warning, created later, solved case h04 (20/20) and tied on the set.
   `build`, which builds in Delphi 13: **done**. Study with 10 new programs, rules written first: **done**
   (`evals/improvement`), 58 of 60 with the server and 33 of 60 without it.
9. Publication on GitHub: MIT license and automatic tests **ready**; **published**. Demonstration with screens **done**
   (`demo`).
