unit ArvoreProdutos;

interface

procedure AdicionarNo(const Chave: string; Item: Pointer);
function BuscarNo(const Chave: string): Pointer;

implementation

uses TiposBase;

type
  TNo = record
    Chave: string;
    Ref: TRefItem;
  end;

var
  Nos: array of TNo;

procedure AdicionarNo(const Chave: string; Item: Pointer);
var
  N: Integer;
begin
  N := Length(Nos);
  SetLength(Nos, N + 1);
  Nos[N].Chave := Chave;
  Nos[N].Ref := TRefItem(Item);
end;

function BuscarNo(const Chave: string): Pointer;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to High(Nos) do
    if Nos[I].Chave = Chave then
      Result := Pointer(Nos[I].Ref);
end;

end.
