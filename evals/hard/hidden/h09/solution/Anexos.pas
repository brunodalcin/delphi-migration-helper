unit Anexos;

interface

procedure ProtegerAnexo(const Origem, Destino: string);

implementation

uses BlocoBinario, Embaralhador;

procedure ProtegerAnexo(const Origem, Destino: string);
begin
  GravarBloco(Destino, Embaralhar(LerBloco(Origem)));
end;

end.
