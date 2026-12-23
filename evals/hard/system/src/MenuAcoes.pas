unit MenuAcoes;

interface

uses Classes;

procedure VincularAcao(Componente: TComponent; Acao: Pointer);

implementation

procedure VincularAcao(Componente: TComponent; Acao: Pointer);
begin
  Componente.Tag := Integer(Acao);
end;

end.
