# Arquivos de dados

Os arquivos sao lidos tambem pelo sistema da matriz, que nao sera alterado. O formato nao muda.
Textos em Windows-1252, um byte por letra, completados com zeros.

## Produtos.dat: registros de 50 bytes

| Campo | Bytes |
|---|---|
| Codigo | 4, inteiro |
| Nome | 30, com zero no final (ate 29 letras) |
| Unidade | 4, com zero no final (ate 3 letras) |
| Preco | 8, inteiro, em decimos de milesimo |
| Estoque | 4, inteiro |

## Usuarios.dat: registros de 20 bytes

| Campo | Bytes |
|---|---|
| Login | 16: tamanho em 1 byte e ate 15 letras |
| Senha | 4, codigo calculado sobre os 20 primeiros bytes da senha |

Ninguem deve precisar trocar a senha por causa de uma atualizacao do sistema.
