unit IndiceClientes;

interface

function ChaveCliente(const Nome: string): Cardinal;

implementation

{$Q-}{$R-}

type
  TTexto1252 = type AnsiString(1252);

function ChaveCliente(const Nome: string): Cardinal;
var
  I: Integer;
  Bytes: TTexto1252;
begin
  Result := 0;
  Bytes := TTexto1252(Nome);
  for I := 1 to Length(Bytes) do
    Result := Result * 31 + Cardinal(Ord(Bytes[I]));
end;

end.
