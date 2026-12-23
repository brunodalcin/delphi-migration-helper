unit Despachante;

interface

uses Classes;

function AcaoDoComponente(Componente: TComponent): Pointer;

implementation

function AcaoDoComponente(Componente: TComponent): Pointer;
begin
  Result := Pointer(Componente.Tag);
end;

end.
