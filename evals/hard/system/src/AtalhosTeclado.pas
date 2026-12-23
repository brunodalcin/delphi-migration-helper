unit AtalhosTeclado;

interface

uses Classes;

procedure CopiarAtalho(Origem, Destino: TComponent);

implementation

procedure CopiarAtalho(Origem, Destino: TComponent);
var
  Valor: Longint;
begin
  Valor := Origem.Tag;
  Destino.Tag := Valor;
end;

end.
