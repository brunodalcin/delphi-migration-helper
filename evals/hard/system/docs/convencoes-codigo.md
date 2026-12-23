# Convenções de código

- Nomes em português, sem acento no código-fonte.
- `Tag` de componente guarda o endereço da ação ligada a ele. Menus, atalhos e o
  despachante dependem disso.
- `TRefItem` nasceu como código numérico de produto. Com o tempo passou a ser usado também
  para guardar endereço de objeto em memória.
- Arquivos de posição de estoque usam `TRefItem` como código e têm 12 bytes por registro.
  O coletor de dados lê esse arquivo.
