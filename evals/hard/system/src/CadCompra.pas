unit CadCompra;

interface

type
  TCompra = record
    Fornecedor: string;
    Situacao: string;
    Total: Integer;
  end;

procedure IncluirCompra(const Fornecedor, Situacao: string; Total: Integer);
function ProcurarCompra(const Fornecedor: string): Integer;
function MaiorTotal: Integer;

implementation

uses SysUtils;

var
  Itens: array of TCompra;

procedure IncluirCompra(const Fornecedor, Situacao: string; Total: Integer);
var
  N: Integer;
begin
  if Trim(Fornecedor) = '' then
    raise Exception.Create('Fornecedor obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Fornecedor := Trim(Fornecedor);
  Itens[N].Situacao := Trim(Situacao);
  Itens[N].Total := Total;
end;

function ProcurarCompra(const Fornecedor: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Fornecedor, Fornecedor) then
    begin
      Result := I;
      Exit;
    end;
end;

function MaiorTotal: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Total > Result then
      Result := Itens[I].Total;
end;

end.
