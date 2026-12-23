unit Embaralhador;

interface

function Embaralhar(const Dados: RawByteString): RawByteString;

implementation

function Embaralhar(const Dados: RawByteString): RawByteString;
var
  I: Integer;
begin
  Result := Dados;
  for I := 1 to Length(Result) do
    Result[I] := AnsiChar(Ord(Result[I]) xor $5A);
end;

end.
