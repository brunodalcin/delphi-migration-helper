unit ResultLoader;

interface

uses ResultTypes;

procedure LoadResultFile(const FileName: string; List: TResultList);

implementation

uses SysUtils, Classes;

function ReadWholeFile(const FileName: string): string;
var
  F: TFileStream;
  Raw: AnsiString;
begin
  F := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Raw, F.Size);
    if F.Size > 0 then
      F.ReadBuffer(Raw[1], F.Size);
    Result := string(Raw);
  finally
    F.Free;
  end;
end;

function NextPart(var Text: string; const Mark: string): string;
var
  P: Integer;
begin
  P := Pos(Mark, Text);
  if P = 0 then
  begin
    Result := Text;
    Text := '';
  end
  else
  begin
    Result := Copy(Text, 1, P - 1);
    Delete(Text, 1, P + Length(Mark) - 1);
  end;
end;

function ParseNumber(const Text: string): Double;
var
  Code: Integer;
begin
  Val(Trim(Text), Result, Code);
  if Code <> 0 then
    raise EResultError.CreateFmt('"%s" is not a number', [Text]);
end;

procedure LoadResultFile(const FileName: string; List: TResultList);
var
  Text, Line: string;
  Item: TBranchResult;
begin
  Text := ReadWholeFile(FileName);
  List.Clear;
  while Text <> '' do
  begin
    Line := NextPart(Text, #13#10);
    if (Trim(Line) = '') or (Line[1] = '#') then
      Continue;
    Item := List.Add;
    Item.Name := Trim(NextPart(Line, ';'));
    Item.Sales := ParseNumber(NextPart(Line, ';'));
    Item.Target := ParseNumber(NextPart(Line, ';'));
    Item.Visits := StrToInt(Trim(NextPart(Line, ';')));
    Item.Orders := StrToInt(Trim(NextPart(Line, ';')));
  end;
end;

end.
