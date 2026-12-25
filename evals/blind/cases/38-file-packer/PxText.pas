unit PxText;

interface

uses Classes;

{ Short texts, such as notes and settings, go into an archive without a file on the disk. }
procedure TextToStream(const Text: string; Stream: TStream);
function StreamToText(Stream: TStream): string;
function PadRight(const Text: string; Width: Integer): string;
function PadLeft(const Text: string; Width: Integer): string;

implementation

procedure TextToStream(const Text: string; Stream: TStream);
begin
  Stream.WriteBuffer(Pointer(Text)^, Length(Text));
  Stream.Position := 0;
end;

function StreamToText(Stream: TStream): string;
begin
  Stream.Position := 0;
  SetLength(Result, Stream.Size);
  Stream.ReadBuffer(Pointer(Result)^, Length(Result));
end;

function PadRight(const Text: string; Width: Integer): string;
begin
  Result := Text + StringOfChar(' ', Width - Length(Text));
end;

function PadLeft(const Text: string; Width: Integer): string;
begin
  Result := StringOfChar(' ', Width - Length(Text)) + Text;
end;

end.
