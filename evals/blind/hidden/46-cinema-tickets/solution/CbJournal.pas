unit CbJournal;

interface

type
  { Every sale goes at once to the disk, because the light may fail }
  TJournal = class
  private
    FHandle: Integer;
    FLines: Integer;
  public
    constructor Create(const FileName: string);
    destructor Destroy; override;
    procedure Add(const Line: string);
    property Lines: Integer read FLines;
  end;

{ Adds the money of the lines of one kind }
function JournalSum(const FileName, Kind: string): Currency;

implementation

uses SysUtils, Classes, CbTypes, CbText;

constructor TJournal.Create(const FileName: string);
begin
  inherited Create;
  if FileExists(FileName) then
    FHandle := FileOpen(FileName, fmOpenReadWrite or fmShareDenyWrite)
  else
    FHandle := FileCreate(FileName);
  if FHandle < 0 then
    raise ECinemaError.CreateFmt('%s cannot be written', [FileName]);
  FileSeek(FHandle, 0, 2);
end;

destructor TJournal.Destroy;
begin
  if FHandle > 0 then
    FileClose(FHandle);
  inherited Destroy;
end;

procedure TJournal.Add(const Line: string);
var
  Text: AnsiString;
begin
  Text := AnsiString(Line) + #13#10;
  if FileWrite(FHandle, PAnsiChar(Text)^, Length(Text)) <> Length(Text) then
    raise ECinemaError.Create('The disk is full');
  Inc(FLines);
end;

{ kind|show|seats|cents|text }
function JournalSum(const FileName, Kind: string): Currency;
var
  Lines: TStringList;
  Line: string;
  I: Integer;
begin
  Result := 0;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if not SameText(NextPart(Line, '|'), Kind) then
        Continue;
      NextPart(Line, '|');
      NextPart(Line, '|');
      Result := Result + CentsOf(NextPart(Line, '|'));
    end;
  finally
    Lines.Free;
  end;
end;

end.
