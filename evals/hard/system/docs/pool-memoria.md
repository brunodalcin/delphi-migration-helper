# Pool de memória

Cada bloco tem um cabeçalho antes da área entregue a quem pediu: dono e tamanho. A
auditoria lê esse cabeçalho diretamente para achar vazamentos.
