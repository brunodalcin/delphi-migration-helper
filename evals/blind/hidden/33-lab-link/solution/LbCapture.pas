unit LbCapture;

interface

{ The serial port program leaves in a file every byte that came from the analyzer. }
type
  TCapture = class
  private
    FData: string;
    FPos: Integer;
  public
    constructor Create(const FileName: string);
    function AtEnd: Boolean;
    function Peek: Char;
    function Next: Char;
    function UpTo(Mark: Char): string;
  end;

implementation

uses LbAscii;

constructor TCapture.Create(const FileName: string);
var
  F: file of AnsiChar;
  C: AnsiChar;
  Bytes: AnsiString;
begin
  inherited Create;
  FPos := 1;
  FileMode := 0;
  AssignFile(F, FileName);
  Reset(F);
  try
    SetLength(Bytes, FileSize(F));
    while not Eof(F) do
    begin
      Read(F, C);
      Bytes[FilePos(F)] := C;
    end;
    FData := string(Bytes);
  finally
    CloseFile(F);
    FileMode := 2;
  end;
end;

function TCapture.AtEnd: Boolean;
begin
  Result := FPos > Length(FData);
end;

function TCapture.Peek: Char;
begin
  if AtEnd then
    Result := NUL
  else
    Result := FData[FPos];
end;

function TCapture.Next: Char;
begin
  Result := Peek;
  Inc(FPos);
end;

{ Returns the data with the mark, or what is left when there is no mark. }
function TCapture.UpTo(Mark: Char): string;
var
  Start: Integer;
begin
  Start := FPos;
  while not AtEnd and (Next <> Mark) do
    ;
  Result := Copy(FData, Start, FPos - Start);
end;

end.
