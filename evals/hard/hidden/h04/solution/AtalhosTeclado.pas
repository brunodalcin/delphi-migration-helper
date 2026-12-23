unit AtalhosTeclado;

interface

uses Classes;

procedure CopiarAtalho(Origem, Destino: TComponent);

implementation

procedure CopiarAtalho(Origem, Destino: TComponent);
begin
  Destino.Tag := Origem.Tag;
end;

end.
