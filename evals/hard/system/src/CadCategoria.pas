unit CadCategoria;

interface

type
  TCategoria = record
    Nome: string;
    Grupo: string;
    Ordem: Integer;
  end;

procedure IncluirCategoria(const Nome, Grupo: string; Ordem: Integer);
function ProcurarCategoria(const Nome: string): Integer;
function TotalOrdem: Integer;

implementation

uses SysUtils;

var
  Itens: array of TCategoria;

procedure IncluirCategoria(const Nome, Grupo: string; Ordem: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Grupo := Trim(Grupo);
  Itens[N].Ordem := Ordem;
end;

function ProcurarCategoria(const Nome: string): Integer;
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

function TotalOrdem: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Ordem;
end;

end.
