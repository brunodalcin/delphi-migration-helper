# Is semantic search better than words?

**No, not here. So the server searches by words, and Claude chooses them.**

This was the first question of the project: does RAG, giving the model rules that a search found, help it to migrate Delphi code?

1. **General Delphi rules add nothing.** Claude Sonnet 5.6 solved 10 of 10 short cases twice without help.
2. **Rules hidden in a small project add nothing either.** In a made-up shop with 40 units and 18 documents, some out of date, it again
   solved 10 of 10 twice. The whole project has 36 KB, so the model can read all of it.
3. **So we measured only the search, in a base too large to read.** For each of 20 units, one document among 3,000 held the rule.

| The right document is in the first 10 | It uses the words of the code | It uses other words |
|---|---|---|
| Words (BM25) | 20 of 20 | 0 of 20 |
| Semantic | 8 of 20 | 1 of 20 |
| Both together | 14 of 20 | 1 of 20 |
| **Words, with synonyms by Claude** | **20 of 20** | **11 of 20** |
| Semantic, with the same synonyms | 14 of 20 | 2 of 20 |
| Both together, with the same synonyms | 18 of 20 | 7 of 20 |

![Search in 3,000 documents](../../docs/charts/search.svg)

- **The rule, written before the measurement:** semantic search goes in only if it finds at least 4 more documents in the second column
  and loses at most 1 in the first. It did neither.
- **The 0 of 20 is no finding.** Those texts were written without the words of the code. So we added the synonyms before measuring
  semantic search. A Claude that saw only the code wrote them, once.
- **Limits:** one small model that was not trained for this (`paraphrase-multilingual-MiniLM-L12-v2`), and made-up texts by a Claude
  model. A larger or trained one may do better.

## Repeat

```
python evals/retrieval/search.py
python evals/retrieval/search.py --model sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2
```

The second line needs `fastembed`.
