unit CadMarca;

interface

type
  TMarca = record
    Nome: string;
    Origem: string;
    Ordem: Integer;
  end;

procedure IncluirMarca(const Nome, Origem: string; Ordem: Integer);
function ProcurarMarca(const Nome: string): Integer;
function MaiorOrdem: Integer;

implementation

uses SysUtils;

var
  Itens: array of TMarca;

procedure IncluirMarca(const Nome, Origem: string; Ordem: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Origem := Trim(Origem);
  Itens[N].Ordem := Ordem;
end;

function ProcurarMarca(const Nome: string): Integer;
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

function MaiorOrdem: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Ordem > Result then
      Result := Itens[I].Ordem;
end;

end.
