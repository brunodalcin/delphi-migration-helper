unit CsLotus;

interface

uses CsSheet;

{ Reads texts and numbers of a sheet of Lotus 1-2-3 (WK1). Returns the number of cells. }
function ImportLotus(const FileName: string; Sheet: TSheet): Integer;

implementation

uses SysUtils, Classes, CsTypes;

const
  opBegin = 0;
  opEnd = 1;
  opInteger = 13;
  opNumber = 14;
  opLabel = 15;
  CellHeadSize = 5;

type
  TRecordHead = packed record
    Code: Word;
    Size: Word;
  end;

  TCellHead = packed record
    Format: Byte;
    Col: Word;
    Row: Word;
  end;

{ A label starts with the sign that says where it goes, and ends with a zero }
function LabelText(Data: PAnsiChar): string;
begin
  Result := string(AnsiString(Data));
  if (Result <> '') and (Result[1] in ['''', '"', '^', '\']) then
    Delete(Result, 1, 1);
end;

function ImportLotus(const FileName: string; Sheet: TSheet): Integer;
var
  F: TFileStream;
  Head: TRecordHead;
  Cell: TCellHead;
  Data: array[0..255] of AnsiChar;
  Small: SmallInt;
  Number: Double;
begin
  Result := 0;
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    F.ReadBuffer(Head, SizeOf(Head));
    if (Head.Code <> opBegin) or (Head.Size <> 2) then
      raise ESheetError.Create('Not a sheet of Lotus');
    F.Seek(Head.Size, soFromCurrent);
    repeat
      F.ReadBuffer(Head, SizeOf(Head));
      if not (Head.Code in [opInteger, opNumber, opLabel]) then
      begin
        F.Seek(Head.Size, soFromCurrent);
        Continue;
      end;
      F.ReadBuffer(Cell, CellHeadSize);
      if (Cell.Col >= ColumnCount) or (Cell.Row >= RowCount) then
      begin
        F.Seek(Head.Size - CellHeadSize, soFromCurrent);
        Continue;
      end;
      Inc(Result);
      case Head.Code of
        opInteger:
          begin
            F.ReadBuffer(Small, SizeOf(Small));
            Sheet.SetNumber(Cell.Col, Cell.Row, Small);
          end;
        opNumber:
          begin
            F.ReadBuffer(Number, SizeOf(Number));
            Sheet.SetNumber(Cell.Col, Cell.Row, Number);
          end;
        opLabel:
          begin
            if Head.Size - CellHeadSize > SizeOf(Data) then
              raise ESheetError.Create('The sheet of Lotus is damaged');
            F.ReadBuffer(Data, Head.Size - CellHeadSize);
            Sheet.SetText(Cell.Col, Cell.Row, LabelText(Data));
          end;
      end;
    until Head.Code = opEnd;
  finally
    F.Free;
  end;
end;

end.
