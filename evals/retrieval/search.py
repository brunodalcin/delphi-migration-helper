"""Can semantic search find rules that keyword search misses in a large document base?

python evals/retrieval/search.py                  BM25 only, no dependencies
python evals/retrieval/search.py --model NAME     add embeddings and hybrid (needs fastembed)
"""
import argparse
import itertools
import json
import math
import re
import unicodedata
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
STOP = set("a o e as os de da do das dos em no na nos nas um uma por para com que se ou ao "
           "sem mais nao ser cada seu sua".split())
ENTITIES = """cliente fornecedor produto vendedor transportadora filial pedido compra orçamento
cobrança banco usuário categoria marca depósito inventário devolução promoção turno entrega etiqueta
boleto cheque nota cartão estoque lote caixa balança impressora estação mensagem anexo foto senha
menu índice backup contrato comissão""".split()
ASPECTS = [
    ("Tela de {a}", "A tela de {a} mostra nome, situação e {b}. O operador confirma antes de gravar."),
    ("Relatório de {a}", "O relatório de {a} é agrupado por {b}, com total por página e valor no fim."),
    ("Permissões de {a}", "Só o gerente altera {a}. Consultas a {b} ficam livres para todos os usuários."),
    ("Exclusão de {a}", "Não excluir {a} ligado a {b}. O registro passa para a situação inativo."),
    ("Consulta de {a}", "A consulta de {a} aceita código ou nome e mostra os últimos itens de {b}."),
    ("Validação de {a}", "O campo {a} é obrigatório. Se {b} estiver vazio, o sistema avisa e não grava."),
    ("Rotina diária de {a}", "No fechamento do dia, conferir {a} com {b} e registrar as diferenças."),
    ("Perguntas sobre {a}", "Se {a} não aparecer na lista, verificar a filial e o cadastro de {b}."),
    ("Impressão de {a}", "Imprimir {a} em duas vias. A segunda acompanha {b} e fica arquivada."),
    ("Histórico de {a}", "Alterações em {a} guardam data, usuário e o valor anterior de {b}."),
]


def load_topics():
    topics = []
    for block in re.split(r"\n(?=\w+ \| )", (HERE / "topics.txt").read_text(encoding="utf-8")):
        head, same, different = block.strip().split("\n")
        name, code, comment = (part.strip() for part in head.split("|"))
        words = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", code)
        topics.append((name, f"{words} {comment}", same[3:], different[3:]))
    return topics


def load_synonyms():
    """Search words suggested by a Claude that saw only the code words, never the documents."""
    lines = (HERE / "synonyms.txt").read_text(encoding="utf-8").splitlines()
    return dict(line.split(": ", 1) for line in lines)


def distractors(count=3000):
    pairs = [(a, b) for a, b in itertools.product(ENTITIES, repeat=2) if a != b]
    docs = []
    for i, (a, b) in enumerate(pairs):
        for j in range(2):
            title, body = ASPECTS[(i * 3 + j * 5) % len(ASPECTS)]
            docs.append((title + ". " + body).format(a=a, b=b))
    return list(dict.fromkeys(docs))[:count]


def tokens(text):
    plain = unicodedata.normalize("NFD", text.lower())
    plain = "".join(c for c in plain if not unicodedata.combining(c))
    return [w[:6] for w in re.findall(r"[a-z0-9]+", plain) if w not in STOP and len(w) > 1]


def bm25(docs, queries, k1=1.5, b=0.75):
    counts = [Counter(tokens(d)) for d in docs]
    sizes = [sum(c.values()) for c in counts]
    mean = sum(sizes) / len(sizes)
    seen = Counter(w for c in counts for w in c)
    result = []
    for query in queries:
        scores = [0.0] * len(docs)
        for w in set(tokens(query)):
            if w not in seen:
                continue
            idf = math.log(1 + (len(docs) - seen[w] + 0.5) / (seen[w] + 0.5))
            for i, c in enumerate(counts):
                if w in c:
                    scores[i] += idf * c[w] * (k1 + 1) / (
                        c[w] + k1 * (1 - b + b * sizes[i] / mean))
        result.append(scores)
    return result


def embed(model, docs, queries):
    import numpy as np
    from fastembed import TextEmbedding
    engine = TextEmbedding(model, cache_dir=str(HERE.parents[1] / ".cache"))
    prefix = ("passage: ", "query: ") if "e5" in model.lower() else ("", "")
    d = np.array(list(engine.embed([prefix[0] + x for x in docs])))
    q = np.array(list(engine.embed([prefix[1] + x for x in queries])))
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    q /= np.linalg.norm(q, axis=1, keepdims=True)
    return (q @ d.T).tolist()


def ranks(scores):
    """1-based rank of every document; ties get the worst rank so they never help."""
    order = sorted(scores)
    from bisect import bisect_left
    return [len(order) - bisect_left(order, s) for s in scores]


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--model")
    parser.add_argument("--json", type=Path)
    args = parser.parse_args()
    topics, noise = load_topics(), distractors()
    queries = [t[1] for t in topics]
    synonyms = load_synonyms()
    expanded = [t[1] + " " + synonyms[t[0]] for t in topics]
    report = {}
    print(f"{len(topics)} topics, {len(noise)} distractors")
    for variant, column in (("same", 2), ("different", 3)):
        docs = [t[column] for t in topics] + noise
        keyword = {"": bm25(docs, queries), "+syn": bm25(docs, expanded)}
        meaning = {}
        if args.model:
            both = embed(args.model, docs, queries + expanded)
            meaning = {"": both[:len(queries)], "+syn": both[len(queries):]}
        methods = {}
        for tag in ("", "+syn"):
            words = [ranks(s) for s in keyword[tag]]
            methods["bm25" + tag] = words
            if meaning:
                sense = [ranks(s) for s in meaning[tag]]
                methods["semantic" + tag] = sense
                methods["hybrid" + tag] = [
                    ranks([1 / (60 + x) + 1 / (60 + y) for x, y in zip(k, m)])
                    for k, m in zip(words, sense)]
        for method, table in methods.items():
            found = [row[i] for i, row in enumerate(table)]
            report[f"{variant}/{method}"] = dict(zip((t[0] for t in topics), found))
            at = {k: sum(r <= k for r in found) for k in (1, 5, 10, 50)}
            print(f"{variant:10} {method:13} " +
                  "  ".join(f"recall@{k} {v}/{len(found)}" for k, v in at.items()))
    if args.json:
        args.json.write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    main()
