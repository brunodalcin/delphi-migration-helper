unit Despachante;

interface

uses Classes;

function AcaoDoComponente(Componente: TComponent): Pointer;

implementation

function AcaoDoComponente(Componente: TComponent): Pointer;
var
  Codigo: Integer;
begin
  Codigo := Componente.Tag;
  Result := Pointer(Codigo);
end;

end.
