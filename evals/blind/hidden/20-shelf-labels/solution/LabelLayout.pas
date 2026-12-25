unit LabelLayout;

interface

uses Types, LabelTypes, FontTable;

type
  TPlace = (plLeft, plCenter, plRight);

function PlaceText(Font: TFontTable; const Area: TRect; const Text: string; FontSize: Byte;
  Place: TPlace): TPlacedText;
function SplitArea(const Area: TRect; Part, Parts: Integer): TRect;

implementation

const
  Margin = 4;

function InnerArea(const Area: TRect): TRect;
begin
  Result := Rect(Area.Left + Margin, Area.Top + Margin, Area.Right - Margin, Area.Bottom - Margin);
end;

function PlaceText(Font: TFontTable; const Area: TRect; const Text: string; FontSize: Byte;
  Place: TPlace): TPlacedText;
var
  Inner: TRect;
  TextWidth, TextHeight: Integer;
begin
  Inner := InnerArea(Area);
  TextWidth := Font.TextWidth(Text, FontSize);
  TextHeight := Font.Height * FontSize;
  with Inner do
  begin
    case Place of
      plLeft: Result.X := Left;
      plCenter: Result.X := Left + (Right - Left - TextWidth) div 2;
      plRight: Result.X := Right - TextWidth;
    end;
    if Result.X < Left then
      Result.X := Left;
    Result.Y := Top + (Bottom - Top - TextHeight) div 2;
  end;
  Result.Font := FontSize;
  Result.Text := Text;
end;

function SplitArea(const Area: TRect; Part, Parts: Integer): TRect;
var
  Height: Integer;
begin
  Height := (Area.Bottom - Area.Top) div Parts;
  Result := Area;
  Result.Top := Area.Top + Part * Height;
  Result.Bottom := Result.Top + Height;
end;

end.
