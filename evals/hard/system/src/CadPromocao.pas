unit CadPromocao;

interface

type
  TPromocao = record
    Nome: string;
    Periodo: string;
    Desconto: Integer;
  end;

procedure IncluirPromocao(const Nome, Periodo: string; Desconto: Integer);
function ProcurarPromocao(const Nome: string): Integer;
function MaiorDesconto: Integer;

implementation

uses SysUtils;

var
  Itens: array of TPromocao;

procedure IncluirPromocao(const Nome, Periodo: string; Desconto: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Periodo := Trim(Periodo);
  Itens[N].Desconto := Desconto;
end;

function ProcurarPromocao(const Nome: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Nome, Nome) then
    begin
      Result := I;
      Exit;
    end;
end;

function MaiorDesconto: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Desconto > Result then
      Result := Itens[I].Desconto;
end;

end.
