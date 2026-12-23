unit CadFilial;

interface

type
  TFilial = record
    Nome: string;
    Cidade: string;
    Numero: Integer;
  end;

procedure IncluirFilial(const Nome, Cidade: string; Numero: Integer);
function ProcurarFilial(const Nome: string): Integer;
function MaiorNumero: Integer;

implementation

uses SysUtils;

var
  Itens: array of TFilial;

procedure IncluirFilial(const Nome, Cidade: string; Numero: Integer);
var
  N: Integer;
begin
  if Trim(Nome) = '' then
    raise Exception.Create('Nome obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Nome := Trim(Nome);
  Itens[N].Cidade := Trim(Cidade);
  Itens[N].Numero := Numero;
end;

function ProcurarFilial(const Nome: string): Integer;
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

function MaiorNumero: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Numero > Result then
      Result := Itens[I].Numero;
end;

end.
