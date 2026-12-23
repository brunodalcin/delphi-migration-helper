unit CadDevolucao;

interface

type
  TDevolucao = record
    Cliente: string;
    Motivo: string;
    Valor: Integer;
  end;

procedure IncluirDevolucao(const Cliente, Motivo: string; Valor: Integer);
function ProcurarDevolucao(const Cliente: string): Integer;
function TotalValor: Integer;

implementation

uses SysUtils;

var
  Itens: array of TDevolucao;

procedure IncluirDevolucao(const Cliente, Motivo: string; Valor: Integer);
var
  N: Integer;
begin
  if Trim(Cliente) = '' then
    raise Exception.Create('Cliente obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Cliente := Trim(Cliente);
  Itens[N].Motivo := Trim(Motivo);
  Itens[N].Valor := Valor;
end;

function ProcurarDevolucao(const Cliente: string): Integer;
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

function TotalValor: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Valor;
end;

end.
