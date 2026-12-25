unit CallArchive;

interface

uses CallBill;

type
  TArchivedBill = record
    Extension: string;
    Owner: string;
    Month: Integer;       { year * 100 + month }
    Calls: Integer;
    Seconds: Integer;
    Cost: Currency;
  end;

  TArchivedBills = array of TArchivedBill;

procedure ArchiveBill(const FileName: string; Bill: TBill; Month: Integer);
function ReadArchive(const FileName, Extension: string): TArchivedBills;

implementation

uses SysUtils, Classes, CallTypes;

type
  TBillRec = packed record
    Extension: string[6];
    Owner: string[25];
    Month: Longint;
    Calls: Longint;
    Seconds: Longint;
    Cost: Currency;
  end;

{ The rest of the field stays with zeros, because an old program compares whole records. }
procedure PutShort(const Text: string; var Field; MaxLength: Integer);
var
  Size: Integer;
  Dest: PAnsiChar;
  Raw: AnsiString;
begin
  Raw := AnsiString(Text);
  Size := Length(Raw);
  if Size > MaxLength then
    Size := MaxLength;
  Dest := @Field;
  Dest^ := AnsiChar(Size);
  Inc(Dest);
  if Size > 0 then
    Move(Raw[1], Dest^, Size);
end;

procedure ArchiveBill(const FileName: string; Bill: TBill; Month: Integer);
var
  F: TFileStream;
  Rec: TBillRec;
begin
  if FileExists(FileName) then
    F := TFileStream.Create(FileName, fmOpenReadWrite or fmShareExclusive)
  else
    F := TFileStream.Create(FileName, fmCreate);
  try
    if F.Size mod SizeOf(Rec) <> 0 then
      raise ECallError.CreateFmt('Archive %s is damaged', [FileName]);
    F.Seek(0, soFromEnd);
    FillChar(Rec, SizeOf(Rec), 0);
    PutShort(Bill.Extension, Rec.Extension, SizeOf(Rec.Extension) - 1);
    PutShort(Bill.Owner, Rec.Owner, SizeOf(Rec.Owner) - 1);
    Rec.Month := Month;
    Rec.Calls := Bill.Calls.Count;
    Rec.Seconds := Bill.Seconds;
    Rec.Cost := Bill.Cost;
    F.WriteBuffer(Rec, SizeOf(Rec));
  finally
    F.Free;
  end;
end;

function ReadArchive(const FileName, Extension: string): TArchivedBills;
var
  F: TFileStream;
  Rec: TBillRec;
  Count: Integer;
begin
  Result := nil;
  Count := 0;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    while F.Read(Rec, SizeOf(Rec)) = SizeOf(Rec) do
      if string(Rec.Extension) = Extension then
      begin
        Inc(Count);
        SetLength(Result, Count);
        Result[Count - 1].Extension := string(Rec.Extension);
        Result[Count - 1].Owner := string(Rec.Owner);
        Result[Count - 1].Month := Rec.Month;
        Result[Count - 1].Calls := Rec.Calls;
        Result[Count - 1].Seconds := Rec.Seconds;
        Result[Count - 1].Cost := Rec.Cost;
      end;
  finally
    F.Free;
  end;
end;

end.
