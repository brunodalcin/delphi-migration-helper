unit PoolMemoria;

interface

function AlocarBloco(Tamanho: Integer; Dono: Pointer): Pointer;
procedure LiberarBloco(Bloco: Pointer);

implementation

uses TiposBase;

function AlocarBloco(Tamanho: Integer; Dono: Pointer): Pointer;
var
  P: PChar;
begin
  GetMem(P, Tamanho + CABECALHO_BLOCO);
  PInteger(P)^ := Integer(Dono);
  PInteger(P + 4)^ := Tamanho;
  Result := P + CABECALHO_BLOCO;
end;

procedure LiberarBloco(Bloco: Pointer);
var
  P: PChar;
begin
  P := PChar(Bloco) - CABECALHO_BLOCO;
  FreeMem(P);
end;

end.
