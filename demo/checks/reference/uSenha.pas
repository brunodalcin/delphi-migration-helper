unit uSenha;

{ Usuarios do sistema. O formato do arquivo esta em docs/arquivos.md. }

interface

uses
  SysUtils, Classes;

function CodigoSenha(const Senha: string): Longword;
function SenhaConfere(const Arquivo, Login, Senha: string): Boolean;

implementation

type
  TRegUsuario = packed record
    Login: string[15];
    Senha: Longword;
  end;

function CodigoSenha(const Senha: string): Longword;
var
  Bloco: array[0..19] of Byte;
  Texto: AnsiString;
  I, Tamanho: Integer;
begin
  FillChar(Bloco, SizeOf(Bloco), 0);
  Texto := AnsiString(Senha);
  Tamanho := Length(Texto);
  if Tamanho > SizeOf(Bloco) then
    Tamanho := SizeOf(Bloco);
  if Tamanho > 0 then
    Move(Texto[1], Bloco, Tamanho);
  Result := 5381;
  for I := 0 to High(Bloco) do
    Result := ((Result shl 5) or (Result shr 27)) xor Bloco[I];
end;

function SenhaConfere(const Arquivo, Login, Senha: string): Boolean;
var
  Fluxo: TFileStream;
  Reg: TRegUsuario;
begin
  Result := False;
  Fluxo := TFileStream.Create(Arquivo, fmOpenRead or fmShareDenyWrite);
  try
    while Fluxo.Read(Reg, SizeOf(Reg)) = SizeOf(Reg) do
      if AnsiCompareText(string(Reg.Login), Login) = 0 then
      begin
        Result := Reg.Senha = CodigoSenha(Senha);
        Exit;
      end;
  finally
    Fluxo.Free;
  end;
end;

end.
