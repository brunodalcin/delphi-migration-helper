unit CadInventario;

interface

type
  TInventario = record
    Deposito: string;
    Situacao: string;
    Contagem: Integer;
  end;

procedure IncluirInventario(const Deposito, Situacao: string; Contagem: Integer);
function ProcurarInventario(const Deposito: string): Integer;
function MaiorContagem: Integer;

implementation

uses SysUtils;

var
  Itens: array of TInventario;

procedure IncluirInventario(const Deposito, Situacao: string; Contagem: Integer);
var
  N: Integer;
begin
  if Trim(Deposito) = '' then
    raise Exception.Create('Deposito obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Deposito := Trim(Deposito);
  Itens[N].Situacao := Trim(Situacao);
  Itens[N].Contagem := Contagem;
end;

function ProcurarInventario(const Deposito: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Deposito, Deposito) then
    begin
      Result := I;
      Exit;
    end;
end;

function MaiorContagem: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Contagem > Result then
      Result := Itens[I].Contagem;
end;

end.
