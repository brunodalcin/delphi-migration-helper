# Configuração da estação (.cfg)

Arquivo binário de 24 bytes, lido também pelo instalador, que continua em Delphi 7 e não
será migrado.

| Início | Tamanho | Conteúdo |
|---|---|---|
| 0 | 16 | Nome da estação em Windows-1252, terminado em zero |
| 16 | 4 | Reservado, sempre zero |
| 20 | 4 | Porta |
