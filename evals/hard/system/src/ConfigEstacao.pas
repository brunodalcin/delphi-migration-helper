unit ConfigEstacao;

interface

procedure GravarConfig(const Arquivo, Nome: string; Porta: Integer);
procedure LerConfig(const Arquivo: string; out Nome: string; out Porta: Integer);

implementation

uses SysUtils, Classes;

type
  TConfig = record
    Nome: array[0..15] of Char;
    Contexto: Pointer;
    Porta: Integer;
  end;

procedure GravarConfig(const Arquivo, Nome: string; Porta: Integer);
var
  F: TFileStream;
  C: TConfig;
begin
  FillChar(C, SizeOf(C), 0);
  StrPLCopy(@C.Nome[0], Nome, SizeOf(C.Nome) - 1);
  C.Porta := Porta;
  F := TFileStream.Create(Arquivo, fmCreate);
  try
    F.WriteBuffer(C, SizeOf(C));
  finally
    F.Free;
  end;
end;

procedure LerConfig(const Arquivo: string; out Nome: string; out Porta: Integer);
var
  F: TFileStream;
  C: TConfig;
begin
  F := TFileStream.Create(Arquivo, fmOpenRead);
  try
    F.ReadBuffer(C, SizeOf(C));
  finally
    F.Free;
  end;
  Nome := PChar(@C.Nome[0]);
  Porta := C.Porta;
end;

end.
