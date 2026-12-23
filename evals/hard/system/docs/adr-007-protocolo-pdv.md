# ADR 007: protocolo 2 da fila do PDV

**Situação:** aceita.

O servidor do PDV já foi reescrito. Ele recebe dois formatos:

- **Versão 1:** só de clientes compilados em Delphi anterior ao 2009.
- **Versão 2:** obrigatória para clientes compilados em Delphi com string Unicode.

Formato da versão 2: versão (1 byte, valor 2), tamanho em **caracteres** (4 bytes) e texto
em UTF-16 little-endian, sem terminador.

O servidor recusa versão 1 vinda de um cliente novo.
