unit CadTurno;

interface

type
  TTurno = record
    Operador: string;
    Situacao: string;
    Fundo: Integer;
  end;

procedure IncluirTurno(const Operador, Situacao: string; Fundo: Integer);
function ProcurarTurno(const Operador: string): Integer;
function TotalFundo: Integer;

implementation

uses SysUtils;

var
  Itens: array of TTurno;

procedure IncluirTurno(const Operador, Situacao: string; Fundo: Integer);
var
  N: Integer;
begin
  if Trim(Operador) = '' then
    raise Exception.Create('Operador obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Operador := Trim(Operador);
  Itens[N].Situacao := Trim(Situacao);
  Itens[N].Fundo := Fundo;
end;

function ProcurarTurno(const Operador: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Operador, Operador) then
    begin
      Result := I;
      Exit;
    end;
end;

function TotalFundo: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    Result := Result + Itens[I].Fundo;
end;

end.
