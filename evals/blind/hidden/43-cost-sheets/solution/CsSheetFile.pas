unit CsSheetFile;

interface

uses CsSheet, CsColumns;

procedure SaveSheet(const FileName: string; Sheet: TSheet; Columns: TColumns);
procedure LoadSheet(const FileName: string; Sheet: TSheet; Columns: TColumns);

implementation

uses SysUtils, Classes, CsTypes;

type
  TFileHead = packed record
    Mark: Cardinal;
    Cells: Word;
    Columns: Byte;
  end;

  TCellHead = packed record
    Col: Byte;
    Row: Word;
    Size: Word;
  end;

  TColumnRec = packed record
    Caption: string[15];
    Width: Byte;
    Decimals: Byte;
  end;

const
  FileMark = $31425343;

procedure SaveSheet(const FileName: string; Sheet: TSheet; Columns: TColumns);
var
  F: TFileStream;
  Head: TFileHead;
  CellHead: TCellHead;
  Rec: TColumnRec;
  I: Integer;
  Caption: string;
  Text: AnsiString;
begin
  F := TFileStream.Create(FileName, fmCreate);
  try
    Head.Mark := FileMark;
    Head.Cells := 0;
    for I := 0 to Sheet.Count - 1 do
      if Sheet[I].Kind <> ckEmpty then
        Inc(Head.Cells);
    Head.Columns := Columns.LastUsed + 1;
    F.WriteBuffer(Head, SizeOf(Head));
    for I := 0 to Head.Columns - 1 do
    begin
      FillChar(Rec, SizeOf(Rec), 0);
      Caption := Columns[I].Caption;
      Rec.Caption := ShortString(Caption);
      Rec.Width := Columns[I].Width;
      Rec.Decimals := Columns[I].Decimals;
      F.WriteBuffer(Rec, SizeOf(Rec));
    end;
    for I := 0 to Sheet.Count - 1 do
    begin
      if Sheet[I].Kind = ckEmpty then
        Continue;
      Text := AnsiString(Sheet[I].Text);
      CellHead.Col := Sheet[I].Col;
      CellHead.Row := Sheet[I].Row;
      CellHead.Size := Length(Text);
      F.WriteBuffer(CellHead, SizeOf(CellHead));
      F.WriteBuffer(Text[1], CellHead.Size);
    end;
  finally
    F.Free;
  end;
end;

procedure LoadSheet(const FileName: string; Sheet: TSheet; Columns: TColumns);
var
  F: TFileStream;
  Head: TFileHead;
  CellHead: TCellHead;
  Rec: TColumnRec;
  I: Integer;
  Text: AnsiString;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if F.Read(Head, SizeOf(Head)) <> SizeOf(Head) then
      Head.Mark := 0;
    if Head.Mark <> FileMark then
      raise ESheetError.CreateFmt('%s is not a cost sheet', [ExtractFileName(FileName)]);
    Sheet.Clear;
    Columns.Reset;
    for I := 0 to Head.Columns - 1 do
    begin
      F.ReadBuffer(Rec, SizeOf(Rec));
      Columns.Define(I, string(Rec.Caption), Rec.Width, Rec.Decimals);
    end;
    for I := 1 to Head.Cells do
    begin
      F.ReadBuffer(CellHead, SizeOf(CellHead));
      SetLength(Text, CellHead.Size);
      F.ReadBuffer(Text[1], CellHead.Size);
      Sheet.SetText(CellHead.Col, CellHead.Row, string(Text));
    end;
  finally
    F.Free;
  end;
end;

end.
