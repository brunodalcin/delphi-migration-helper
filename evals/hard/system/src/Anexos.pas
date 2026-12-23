unit Anexos;

interface

procedure ProtegerAnexo(const Origem, Destino: string);

implementation

uses BlocoBinario, Embaralhador;

procedure ProtegerAnexo(const Origem, Destino: string);
var
  Dados: string;
begin
  Dados := LerBloco(Origem);
  GravarBloco(Destino, Embaralhar(Dados));
end;

end.
