unit TiposBase;

interface

type
  TRefItem = Integer;

  PCabecalhoBloco = ^TCabecalhoBloco;
  TCabecalhoBloco = record
    Dono: Pointer;
    Tamanho: NativeInt;
  end;

const
  CABECALHO_BLOCO = SizeOf(TCabecalhoBloco);

implementation

end.
