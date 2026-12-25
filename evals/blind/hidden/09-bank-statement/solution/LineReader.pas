unit LineReader;

interface

uses Classes;

type
  TStreamReader = class
  private
    FStream: TStream;
    FBuffer: array[0..255] of AnsiChar;
    FUsed: Integer;
    FNext: Integer;
    FLineNumber: Integer;
    function Fill: Boolean;
  public
    constructor Create(AStream: TStream);
    function NextLine(out Line: string): Boolean;
    property LineNumber: Integer read FLineNumber;
  end;

implementation

constructor TStreamReader.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
end;

function TStreamReader.Fill: Boolean;
begin
  FUsed := FStream.Read(FBuffer, SizeOf(FBuffer));
  FNext := 0;
  Result := FUsed > 0;
end;

function TStreamReader.NextLine(out Line: string): Boolean;
var
  Ch: AnsiChar;
  Raw: AnsiString;
begin
  Raw := '';
  Result := False;
  while (FNext < FUsed) or Fill do
  begin
    Result := True;
    Ch := FBuffer[FNext];
    Inc(FNext);
    if Ch = #10 then
      Break;
    if Ch <> #13 then
      Raw := Raw + Ch;
  end;
  Line := string(Raw);
  if Result then
    Inc(FLineNumber);
end;

end.
