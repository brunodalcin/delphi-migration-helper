unit CadCobranca;

interface

type
  TCobranca = record
    Cliente: string;
    Banco: string;
    Valor: Integer;
  end;

procedure IncluirCobranca(const Cliente, Banco: string; Valor: Integer);
function ProcurarCobranca(const Cliente: string): Integer;
function MaiorValor: Integer;

implementation

uses SysUtils;

var
  Itens: array of TCobranca;

procedure IncluirCobranca(const Cliente, Banco: string; Valor: Integer);
var
  N: Integer;
begin
  if Trim(Cliente) = '' then
    raise Exception.Create('Cliente obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Cliente := Trim(Cliente);
  Itens[N].Banco := Trim(Banco);
  Itens[N].Valor := Valor;
end;

function ProcurarCobranca(const Cliente: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Cliente, Cliente) then
    begin
      Result := I;
      Exit;
    end;
end;

function MaiorValor: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Valor > Result then
      Result := Itens[I].Valor;
end;

end.
