unit ConfigEstacao;

interface

procedure GravarConfig(const Arquivo, Nome: string; Porta: Integer);
procedure LerConfig(const Arquivo: string; out Nome: string; out Porta: Integer);

implementation

uses SysUtils, Classes;

type
  TTexto1252 = type AnsiString(1252);

  TConfig = packed record
    Nome: array[0..15] of AnsiChar;
    Contexto: Cardinal;
    Porta: Integer;
  end;

procedure GravarConfig(const Arquivo, Nome: string; Porta: Integer);
var
  F: TFileStream;
  C: TConfig;
  Bytes: TTexto1252;
  N: Integer;
begin
  FillChar(C, SizeOf(C), 0);
  Bytes := TTexto1252(Nome);
  N := Length(Bytes);
  if N > High(C.Nome) then
    N := High(C.Nome);
  if N > 0 then
    Move(Bytes[1], C.Nome, N);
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
  Bytes: TTexto1252;
  N: Integer;
begin
  F := TFileStream.Create(Arquivo, fmOpenRead);
  try
    F.ReadBuffer(C, SizeOf(C));
  finally
    F.Free;
  end;
  N := 0;
  while (N < Length(C.Nome)) and (C.Nome[N] <> #0) do
    Inc(N);
  SetLength(Bytes, N);
  if N > 0 then
    Move(C.Nome, Bytes[1], N);
  Nome := string(Bytes);
  Porta := C.Porta;
end;

end.
