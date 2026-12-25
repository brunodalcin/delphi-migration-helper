unit PhShelfFile;

interface

uses PhDrugs;

procedure WriteShelfFile(const FileName: string; Table: TDrugTable; Day: TDateTime);
function ReadShelfPrice(const FileName: string; Code: Integer): Currency;

implementation

uses SysUtils, Classes, PhTypes, PhMoney, PhDates, PhText;

type
  TShelfHeader = packed record
    Mark: array[0..3] of AnsiChar;
    Day: Integer;
    Count: Word;
  end;

  TShelfRecord = packed record
    Code: Integer;
    Cents: Integer;
    ClassLetter: AnsiChar;
    Name: array[0..23] of AnsiChar;
  end;

const
  ShelfMark = 'SHF1';

procedure WriteShelfFile(const FileName: string; Table: TDrugTable; Day: TDateTime);
var
  F: TFileStream;
  Header: TShelfHeader;
  Rec: TShelfRecord;
  I, J: Integer;
  Name: AnsiString;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    for J := 0 to 3 do
      Header.Mark[J] := AnsiChar(ShelfMark[J + 1]);
    Header.Day := DayNumber(Day);
    Header.Count := Table.Count;
    F.WriteBuffer(Header, SizeOf(Header));
    for I := 0 to Table.Count - 1 do
    begin
      Rec.Code := Table[I].Code;
      Rec.Cents := MoneyCents(Table[I].Price);
      Rec.ClassLetter := AnsiChar(DrugClassLetters[Table[I].DrugClass]);
      Name := AnsiString(PadRight(Table[I].Name, 24));
      for J := 0 to 23 do
        Rec.Name[J] := Name[J + 1];
      F.WriteBuffer(Rec, SizeOf(Rec));
    end;
  finally
    F.Free;
  end;
end;

function ReadShelfPrice(const FileName: string; Code: Integer): Currency;
var
  F: TFileStream;
  Header: TShelfHeader;
  Rec: TShelfRecord;
  I: Integer;
begin
  Result := 0;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    F.ReadBuffer(Header, SizeOf(Header));
    if string(Header.Mark) <> ShelfMark then
      raise EPharmacyError.Create('Not a file for the shelf readers');
    for I := 1 to Header.Count do
    begin
      F.ReadBuffer(Rec, SizeOf(Rec));
      if Rec.Code = Code then
      begin
        Result := Rec.Cents;
        Result := Result / 100;
        Exit;
      end;
    end;
  finally
    F.Free;
  end;
end;

end.
