unit CadUsuario;

interface

type
  TUsuario = record
    Login: string;
    Perfil: string;
    Nivel: Integer;
  end;

procedure IncluirUsuario(const Login, Perfil: string; Nivel: Integer);
function ProcurarUsuario(const Login: string): Integer;
function MaiorNivel: Integer;

implementation

uses SysUtils;

var
  Itens: array of TUsuario;

procedure IncluirUsuario(const Login, Perfil: string; Nivel: Integer);
var
  N: Integer;
begin
  if Trim(Login) = '' then
    raise Exception.Create('Login obrigatorio');
  N := Length(Itens);
  SetLength(Itens, N + 1);
  Itens[N].Login := Trim(Login);
  Itens[N].Perfil := Trim(Perfil);
  Itens[N].Nivel := Nivel;
end;

function ProcurarUsuario(const Login: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Itens) do
    if SameText(Itens[I].Login, Login) then
    begin
      Result := I;
      Exit;
    end;
end;

function MaiorNivel: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Itens) do
    if Itens[I].Nivel > Result then
      Result := Itens[I].Nivel;
end;

end.
