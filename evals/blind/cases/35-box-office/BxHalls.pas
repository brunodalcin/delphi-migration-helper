unit BxHalls;

interface

uses Classes;

type
  THall = class
  private
    FCode: string;
    FTitle: string;
    FRowSize: Integer;
    FRowZones: string;
  public
    function RowCount: Integer;
    function SeatCount: Integer;
    function ZoneOfRow(Row: Integer): Char;
    function Contains(Row, Number: Integer): Boolean;
    { How far a seat is from the middle of its row, in halves of a seat; negative on the left }
    function Offset(Number: Integer): Integer;
    property Code: string read FCode;
    property Title: string read FTitle;
    property RowSize: Integer read FRowSize;
  end;

  THallList = class
  private
    FHalls: TList;
  public
    constructor Create;
    destructor Destroy; override;
    procedure LoadFromFile(const FileName: string);
    function Find(const Code: string): THall;
  end;

implementation

uses SysUtils, BxTypes, BxText;

function THall.RowCount: Integer;
begin
  Result := Length(FRowZones);
end;

function THall.SeatCount: Integer;
begin
  Result := RowCount * FRowSize;
end;

function THall.ZoneOfRow(Row: Integer): Char;
begin
  Result := FRowZones[Row];
end;

function THall.Contains(Row, Number: Integer): Boolean;
begin
  Result := (Row >= 1) and (Row <= RowCount) and (Number >= 1) and (Number <= FRowSize);
end;

function THall.Offset(Number: Integer): Integer;
begin
  Result := 2 * Number - FRowSize - 1;
end;

constructor THallList.Create;
begin
  inherited Create;
  FHalls := TList.Create;
end;

destructor THallList.Destroy;
var
  I: Integer;
begin
  for I := 0 to FHalls.Count - 1 do
    THall(FHalls[I]).Free;
  FHalls.Free;
  inherited Destroy;
end;

{ code;title;seats in a row;zone of each row, such as AAABB }
procedure THallList.LoadFromFile(const FileName: string);
var
  Lines: TStringList;
  Line: string;
  Hall: THall;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Trim(Line) = '' then
        Continue;
      Hall := THall.Create;
      FHalls.Add(Hall);
      Hall.FCode := UpperCase(NextField(Line));
      Hall.FTitle := NextField(Line);
      Hall.FRowSize := StrToInt(NextField(Line));
      Hall.FRowZones := UpperCase(NextField(Line));
      if (Hall.FRowSize < 1) or (Hall.RowCount < 1) or (Hall.RowCount > 26) then
        raise EBoxError.CreateFmt('The plan of hall %s is wrong', [Hall.FCode]);
    end;
  finally
    Lines.Free;
  end;
end;

function THallList.Find(const Code: string): THall;
var
  I: Integer;
begin
  for I := 0 to FHalls.Count - 1 do
  begin
    Result := THall(FHalls[I]);
    if Result.Code = Code then
      Exit;
  end;
  raise EBoxError.CreateFmt('There is no hall %s', [Code]);
end;

end.
