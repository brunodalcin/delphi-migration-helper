unit Auditoria;

interface

function DonoDoBloco(Bloco: Pointer): Pointer;
function TamanhoDoBloco(Bloco: Pointer): Integer;

implementation

function DonoDoBloco(Bloco: Pointer): Pointer;
begin
  Result := Pointer(PInteger(PChar(Bloco) - 8)^);
end;

function TamanhoDoBloco(Bloco: Pointer): Integer;
begin
  Result := PInteger(PChar(Bloco) - 4)^;
end;

end.
