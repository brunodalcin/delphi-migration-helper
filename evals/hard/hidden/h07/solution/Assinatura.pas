unit Assinatura;

interface

function AssinarBoleto(const Linha: string): string;

implementation

uses SysUtils, SomaAsm;

type
  TTexto1252 = type AnsiString(1252);

function AssinarBoleto(const Linha: string): string;
var
  Bytes: TTexto1252;
begin
  Bytes := TTexto1252(Linha);
  Result := IntToHex(SomaRotativa(PAnsiChar(Bytes), Length(Bytes)), 8);
end;

end.
