unit HtJournal;

interface

uses Classes, HtTypes;

type
  PJournalRec = ^TJournalRec;
  TJournalRec = packed record
    Day: Integer;
    Room: Word;
    Kind: Byte;
    Exported: Byte;
    Cents: Int64;
    Text: string[47];
  end;

  { The whole file is in memory and the records are changed where they are }
  TJournal = class
  private
    FData: TMemoryStream;
    FFileName: string;
    function GetCount: Integer;
    function RecordAt(Index: Integer): PJournalRec;
  public
    constructor Create(const FileName: string);
    destructor Destroy; override;
    procedure Append(Room: Integer; Charge: TCharge);
    function DayTotal(Day: Integer): Currency;
    function MarkExported(Day: Integer): Integer;
    procedure Save;
    property Count: Integer read GetCount;
  end;

implementation

uses SysUtils;

constructor TJournal.Create(const FileName: string);
begin
  inherited Create;
  FFileName := FileName;
  FData := TMemoryStream.Create;
  if FileExists(FileName) then
    FData.LoadFromFile(FileName);
  if FData.Size mod SizeOf(TJournalRec) <> 0 then
    raise EHotelError.Create('The journal is damaged');
end;

destructor TJournal.Destroy;
begin
  FData.Free;
  inherited Destroy;
end;

function TJournal.GetCount: Integer;
begin
  Result := FData.Size div SizeOf(TJournalRec);
end;

function TJournal.RecordAt(Index: Integer): PJournalRec;
begin
  if (Index < 0) or (Index >= Count) then
    raise EHotelError.CreateFmt('No record %d in the journal', [Index]);
  Result := PJournalRec(PAnsiChar(FData.Memory) + Index * SizeOf(TJournalRec));
end;

procedure TJournal.Append(Room: Integer; Charge: TCharge);
var
  Rec: TJournalRec;
begin
  FillChar(Rec, SizeOf(Rec), 0);
  Rec.Day := Charge.Day;
  Rec.Room := Room;
  Rec.Kind := Ord(Charge.Kind);
  Rec.Cents := MoneyCents(Charge.Amount);
  Rec.Text := Charge.Text;
  FData.Seek(0, soFromEnd);
  FData.WriteBuffer(Rec, SizeOf(Rec));
end;

function TJournal.DayTotal(Day: Integer): Currency;
var
  I: Integer;
  Cents: Int64;
begin
  Cents := 0;
  for I := 0 to Count - 1 do
    if RecordAt(I)^.Day = Day then
      Cents := Cents + RecordAt(I)^.Cents;
  Result := CentsToMoney(Cents);
end;

function TJournal.MarkExported(Day: Integer): Integer;
var
  I: Integer;
  Rec: PJournalRec;
begin
  Result := 0;
  for I := 0 to Count - 1 do
  begin
    Rec := RecordAt(I);
    if (Rec^.Day <= Day) and (Rec^.Exported = 0) then
    begin
      Rec^.Exported := 1;
      Inc(Result);
    end;
  end;
end;

procedure TJournal.Save;
begin
  FData.SaveToFile(FFileName);
end;

end.
