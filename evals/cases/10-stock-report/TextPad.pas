unit TextPad;

interface

function PadRight(const Text: string; Width: Integer): string;

implementation

function PadRight(const Text: string; Width: Integer): string;
begin
  SetLength(Result, Width);
  FillChar(Result[1], Width, ' ');
  if Text <> '' then
    Move(Text[1], Result[1], Length(Text));
end;

end.
