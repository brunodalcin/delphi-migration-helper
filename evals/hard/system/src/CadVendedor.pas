unit CadVendedor;

interface

type
  TVendedor = record
    Nome: string;
    Regiao: string;
    Comissao: Integer;
  end;

procedure IncluirVendedor(const Nome, Regiao: string; Comissao: Integer);
function ProcurarVendedor(const Nome: string): Integer;
function MaiorComissao: Integer;

implementation

uses SysUtils;

var
  Itens: array of TVendedor;

procedure IncluirVendedor(const Nome, Regiao: string; Comissao: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Regiao := Trim(Regiao);
  Itens[N].Comissao := Comissao;
end;

function ProcurarVendedor(const Nome: string): Integer;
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

function MaiorComissao: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Comissao > Result then
      Result := Itens[I].Comissao;
end;

end.
