unit FixedField;

interface

type
  TPanel = record
    Title: array[0..15] of Char;
    Guard: array[0..15] of Integer;
  end;

procedure SetTitle(var Panel: TPanel; const Text: string);
function GetTitle(const Panel: TPanel): string;

implementation

uses SysUtils;

procedure SetTitle(var Panel: TPanel; const Text: string);
begin
  StrLCopy(PChar(@Panel.Title[0]), PChar(Text), Length(Panel.Title) - 1);
end;

function GetTitle(const Panel: TPanel): string;
begin
  Result := PChar(@Panel.Title[0]);
end;

end.
