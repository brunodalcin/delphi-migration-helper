unit PoolMemoria;

interface

function AlocarBloco(Tamanho: Integer; Dono: Pointer): Pointer;
procedure LiberarBloco(Bloco: Pointer);

implementation

uses TiposBase;

function AlocarBloco(Tamanho: Integer; Dono: Pointer): Pointer;
var
  P: PCabecalhoBloco;
begin
  GetMem(P, Tamanho + CABECALHO_BLOCO);
  P^.Dono := Dono;
  P^.Tamanho := Tamanho;
  Inc(P);
  Result := P;
end;

procedure LiberarBloco(Bloco: Pointer);
var
  P: PCabecalhoBloco;
begin
  P := PCabecalhoBloco(Bloco);
  Dec(P);
  FreeMem(P);
end;

end.
