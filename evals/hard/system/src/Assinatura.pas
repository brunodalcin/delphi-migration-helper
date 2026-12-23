unit Assinatura;

interface

function AssinarBoleto(const Linha: string): string;

implementation

uses SysUtils, SomaAsm;

function AssinarBoleto(const Linha: string): string;
begin
  Result := IntToHex(SomaRotativa(PChar(Linha), Length(Linha)), 8);
end;

end.
