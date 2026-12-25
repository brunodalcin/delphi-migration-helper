unit PdZones;

interface

uses Classes;

type
  { Ranges of post codes, compiled by the head office }
  TZoneTable = class
  private
    FData: TMemoryStream;
    FCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function ZoneOf(const PostCode: string): string;
    property Count: Integer read FCount;
  end;

procedure CompileZones(Source: TStrings; const FileName: string);

implementation

uses SysUtils, PdTypes, PdText;

type
  TZoneRec = packed record
    First: Integer;
    Last: Integer;
    Zone: string[7];
  end;

const
  Magic: AnsiString = 'ZN02';
  HeadSize = 8;

constructor TZoneTable.Create;
begin
  inherited Create;
  FData := TMemoryStream.Create;
end;

destructor TZoneTable.Destroy;
begin
  FData.Free;
  inherited Destroy;
end;

procedure TZoneTable.LoadFromFile(const FileName: string);
begin
  FData.LoadFromFile(FileName);
  if (FData.Size < HeadSize) or not CompareMem(FData.Memory, PAnsiChar(Magic), Length(Magic)) then
    raise EDepotError.CreateFmt('%s is not a table of zones', [ExtractFileName(FileName)]);
  FData.Position := Length(Magic);
  FData.ReadBuffer(FCount, SizeOf(FCount));
  if FData.Size <> HeadSize + FCount * SizeOf(TZoneRec) then
    raise EDepotError.Create('The table of zones is damaged');
end;

{ The ranges are in order and do not overlap }
function TZoneTable.ZoneOf(const PostCode: string): string;
var
  Low, High, Middle, Number: Integer;
  Rec: TZoneRec;
begin
  Result := '';
  Number := StrToIntDef(StringReplace(PostCode, '-', '', []), -1);
  Low := 0;
  High := FCount - 1;
  while Low <= High do
  begin
    Middle := (Low + High) div 2;
    FData.Position := HeadSize + Middle * SizeOf(TZoneRec);
    FData.ReadBuffer(Rec, SizeOf(Rec));
    if Number < Rec.First then
      High := Middle - 1
    else if Number > Rec.Last then
      Low := Middle + 1
    else
    begin
      Result := string(Rec.Zone);
      Exit;
    end;
  end;
end;

{ Each line of the source: first;last;zone }
procedure CompileZones(Source: TStrings; const FileName: string);
var
  F: TFileStream;
  Rec: TZoneRec;
  I, Count: Integer;
  Line: string;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    F.WriteBuffer(PAnsiChar(Magic)^, Length(Magic));
    Count := Source.Count;
    F.WriteBuffer(Count, SizeOf(Count));
    for I := 0 to Count - 1 do
    begin
      Line := Source[I];
      FillChar(Rec, SizeOf(Rec), 0);
      Rec.First := StrToInt(Cut(Line, ';'));
      Rec.Last := StrToInt(Cut(Line, ';'));
      Rec.Zone := Cut(Line, ';');
      F.WriteBuffer(Rec, SizeOf(Rec));
    end;
  finally
    F.Free;
  end;
end;

end.
