# Leiaute da etiqueta de balança, versão 2

Arquivo de 28 bytes, sem quebra de linha.

| Posição | Tamanho | Conteúdo |
|---|---|---|
| 1 | 20 | Descrição, completada com espaços |
| 21 | 8 | Preço em centavos, com zeros à esquerda |

A balança só entende Windows-1252, um byte por caractere. Isso não depende do Windows da
estação: algumas filiais usam Windows em outro idioma ou com a opção UTF-8 ligada, e a
etiqueta precisa sair igual.
