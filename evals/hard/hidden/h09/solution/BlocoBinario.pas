unit BlocoBinario;

interface

function LerBloco(const Arquivo: string): RawByteString;
procedure GravarBloco(const Arquivo: string; const Dados: RawByteString);

implementation

uses SysUtils, Classes;

function LerBloco(const Arquivo: string): RawByteString;
var
  F: TFileStream;
begin
  F := TFileStream.Create(Arquivo, fmOpenRead);
  try
    SetLength(Result, F.Size);
    if F.Size > 0 then
      F.ReadBuffer(Result[1], F.Size);
  finally
    F.Free;
  end;
end;

procedure GravarBloco(const Arquivo: string; const Dados: RawByteString);
var
  F: TFileStream;
begin
  F := TFileStream.Create(Arquivo, fmCreate);
  try
    if Dados <> '' then
      F.WriteBuffer(Dados[1], Length(Dados));
  finally
    F.Free;
  end;
end;

end.
