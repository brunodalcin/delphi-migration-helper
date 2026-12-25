unit ShelfLabels;

interface

procedure ClearLabels;
procedure SetLabelSize(Width, Height: Integer);
procedure LoadFont(const FileName: string);
procedure AddLabel(const Code, Name, Place: string; Price: Currency);
function LabelCount: Integer;
function TextWidth(const Text: string): Integer;
procedure SaveLabels(const FileName: string; Copies: Integer);

implementation

uses SysUtils, Classes, Types, LabelTypes, FontTable, LabelLayout, LabelFile;

var
  Labels: TList;
  Font: TFontTable;
  LabelArea: TRect;

procedure ClearLabels;
var
  I: Integer;
begin
  for I := 0 to Labels.Count - 1 do
    TShelfLabel(Labels[I]).Free;
  Labels.Clear;
end;

procedure SetLabelSize(Width, Height: Integer);
begin
  if (Width < 40) or (Height < 40) then
    raise ELabelError.Create('Label is too small');
  LabelArea := Rect(0, 0, Width, Height);
end;

procedure LoadFont(const FileName: string);
begin
  Font.LoadFromFile(FileName);
end;

procedure AddLabel(const Code, Name, Place: string; Price: Currency);
begin
  Labels.Add(TShelfLabel.Create(Code, Name, Place, Price));
end;

function LabelCount: Integer;
begin
  Result := Labels.Count;
end;

function TextWidth(const Text: string): Integer;
begin
  Result := Font.TextWidth(Text, SmallFont);
end;

procedure SaveLabels(const FileName: string; Copies: Integer);
var
  Target: TLabelFile;
  Item: TShelfLabel;
  I: Integer;
begin
  Target := TLabelFile.Create(FileName);
  try
    for I := 0 to Labels.Count - 1 do
    begin
      Item := TShelfLabel(Labels[I]);
      Target.StartLabel(Copies);
      Target.AddText(PlaceText(Font, SplitArea(LabelArea, 0, 3), Item.Name, SmallFont, plCenter));
      Target.AddText(PlaceText(Font, SplitArea(LabelArea, 1, 3), Item.PriceText, LargeFont, plRight));
      Target.AddText(PlaceText(Font, SplitArea(LabelArea, 2, 3), Item.Code, SmallFont, plLeft));
      Target.AddText(PlaceText(Font, SplitArea(LabelArea, 2, 3), Item.Place, SmallFont, plRight));
    end;
    Target.Finish;
  finally
    Target.Free;
  end;
end;

initialization
  Labels := TList.Create;
  Font := TFontTable.Create;
  SetLabelSize(400, 180);

finalization
  ClearLabels;
  Font.Free;
  Labels.Free;

end.
