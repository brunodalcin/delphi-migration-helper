# Arquivo do cupom (Cupom.prn)

Um programa residente le o arquivo e manda para a impressora do caixa.

1. `ESC @` (bytes 27 e 64)
2. quantidade de bytes do texto, em 2 bytes, menor primeiro
3. texto em Windows-1252, 40 colunas, linhas terminadas em CR LF
4. 1 byte de conferencia: soma dos bytes do texto, modulo 256

Se a conferencia nao bate, a impressora ignora o cupom sem avisar.
