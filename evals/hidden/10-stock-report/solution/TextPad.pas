unit TextPad;

interface

function PadRight(const Text: string; Width: Integer): string;

implementation

function PadRight(const Text: string; Width: Integer): string;
begin
  Result := Text;
  while Length(Result) < Width do
    Result := Result + ' ';
end;

end.
