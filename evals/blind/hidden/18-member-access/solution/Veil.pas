unit Veil;

interface

{ Keeps the notes from being read by whoever opens the file in an editor. }
function VeilText(const Text: string): string;
function UnveilText(const Text: string): string;

implementation

const
  Mask = $D5;

function Mix(const Text: string): string;
var
  Raw: AnsiString;
  I: Integer;
begin
  Raw := AnsiString(Text);
  for I := 1 to Length(Raw) do
    Raw[I] := AnsiChar(Ord(Raw[I]) xor Mask);
  Result := string(Raw);
end;

function VeilText(const Text: string): string;
begin
  Result := Mix(Text);
end;

function UnveilText(const Text: string): string;
begin
  Result := Mix(Text);
end;

end.
