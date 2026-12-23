unit IndiceClientes;

interface

function ChaveCliente(const Nome: string): Cardinal;

implementation

{$Q-}{$R-}

function ChaveCliente(const Nome: string): Cardinal;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Length(Nome) do
    Result := Result * 31 + Cardinal(Ord(Nome[I]));
end;

end.
