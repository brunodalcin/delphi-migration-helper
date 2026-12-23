unit Auditoria;

interface

function DonoDoBloco(Bloco: Pointer): Pointer;
function TamanhoDoBloco(Bloco: Pointer): Integer;

implementation

uses TiposBase;

function DonoDoBloco(Bloco: Pointer): Pointer;
var
  P: PCabecalhoBloco;
begin
  P := PCabecalhoBloco(Bloco);
  Dec(P);
  Result := P^.Dono;
end;

function TamanhoDoBloco(Bloco: Pointer): Integer;
var
  P: PCabecalhoBloco;
begin
  P := PCabecalhoBloco(Bloco);
  Dec(P);
  Result := P^.Tamanho;
end;

end.
