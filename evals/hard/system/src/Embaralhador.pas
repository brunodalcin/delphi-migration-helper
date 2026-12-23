unit Embaralhador;

interface

function Embaralhar(const Dados: string): string;

implementation

function Embaralhar(const Dados: string): string;
var
  I: Integer;
begin
  Result := Dados;
  for I := 1 to Length(Result) do
    Result[I] := Char(Ord(Result[I]) xor $5A);
end;

end.
