unit CadEntrega;

interface

type
  TEntrega = record
    Destino: string;
    Situacao: string;
    Volumes: Integer;
  end;

procedure IncluirEntrega(const Destino, Situacao: string; Volumes: Integer);
function ProcurarEntrega(const Destino: string): Integer;
function MaiorVolumes: Integer;

implementation

uses SysUtils;

var
  Itens: array of TEntrega;

procedure IncluirEntrega(const Destino, Situacao: string; Volumes: Integer);
var
  N: Integer;
begin
  if Trim(Destino) = '' then
    raise Exception.Create('Destino obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Destino := Trim(Destino);
  Itens[N].Situacao := Trim(Situacao);
  Itens[N].Volumes := Volumes;
end;

function ProcurarEntrega(const Destino: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Destino, Destino) then
    begin
      Result := I;
      Exit;
    end;
end;

function MaiorVolumes: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Volumes > Result then
      Result := Itens[I].Volumes;
end;

end.
