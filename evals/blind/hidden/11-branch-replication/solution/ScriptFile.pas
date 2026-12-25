unit ScriptFile;

interface

uses SysUtils, Classes;

type
  EScriptError = class(Exception);

procedure WriteScriptFile(const FileName: string; Lines: TStrings);
procedure ReadScriptFile(const FileName: string; Lines: TStrings);

implementation

uses Crc32;

const
  ScriptSign = $314C5052;

type
  TScriptHead = packed record
    Sign: LongWord;
    Lines: Integer;
    Size: Integer;
    Check: LongWord;
  end;

procedure WriteScriptFile(const FileName: string; Lines: TStrings);
var
  Stream: TFileStream;
  Head: TScriptHead;
  Raw: AnsiString;
begin
  Raw := AnsiString(Lines.Text);
  Head.Sign := ScriptSign;
  Head.Lines := Lines.Count;
  Head.Size := Length(Raw);
  Head.Check := CrcOf(Pointer(Raw), Head.Size);
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    Stream.WriteBuffer(Head, SizeOf(Head));
    Stream.WriteBuffer(Pointer(Raw)^, Head.Size);
  finally
    Stream.Free;
  end;
end;

procedure ReadScriptFile(const FileName: string; Lines: TStrings);
var
  Stream: TFileStream;
  Body: TMemoryStream;
  Head: TScriptHead;
begin
  Body := TMemoryStream.Create;
  try
    Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
    try
      if Stream.Size < SizeOf(Head) then
        raise EScriptError.Create('Script file is too short');
      Stream.ReadBuffer(Head, SizeOf(Head));
      if (Head.Sign <> ScriptSign) or (Head.Size <> Stream.Size - SizeOf(Head)) then
        raise EScriptError.Create('Not a script file');
      if Head.Size > 0 then
        Body.CopyFrom(Stream, Head.Size);
    finally
      Stream.Free;
    end;
    if CrcOf(Body.Memory, Head.Size) <> Head.Check then
      raise EScriptError.Create('Script file was changed');
    Body.Position := 0;
    Lines.LoadFromStream(Body);
    if Lines.Count <> Head.Lines then
      raise EScriptError.Create('Script file has a wrong number of lines');
  finally
    Body.Free;
  end;
end;

end.
