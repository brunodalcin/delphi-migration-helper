unit CadOrcamento;

interface

type
  TOrcamento = record
    Cliente: string;
    Validade: string;
    Total: Integer;
  end;

procedure IncluirOrcamento(const Cliente, Validade: string; Total: Integer);
function ProcurarOrcamento(const Cliente: string): Integer;
function TotalTotal: Integer;

implementation

uses SysUtils;

var
  Itens: array of TOrcamento;

procedure IncluirOrcamento(const Cliente, Validade: string; Total: Integer);
var
  N: Integer;
begin
  if Trim(Cliente) = '' then
    raise Exception.Create('Cliente obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Cliente := Trim(Cliente);
  Itens[N].Validade := Trim(Validade);
  Itens[N].Total := Total;
end;

function ProcurarOrcamento(const Cliente: string): Integer;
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

function TotalTotal: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Total;
end;

end.
