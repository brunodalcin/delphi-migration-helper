unit SomaAsm;

interface

function SomaRotativa(Dados: Pointer; Tamanho: Integer): Cardinal;

implementation

{$Q-}{$R-}

function SomaRotativa(Dados: Pointer; Tamanho: Integer): Cardinal;
var
  P: PByte;
begin
  Result := 0;
  P := PByte(Dados);
  while Tamanho > 0 do
  begin
    Result := ((Result shl 5) or (Result shr 27)) xor P^;
    Inc(P);
    Dec(Tamanho);
  end;
end;

end.
