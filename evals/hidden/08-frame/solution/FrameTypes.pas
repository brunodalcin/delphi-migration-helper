unit FrameTypes;

interface

type
  TFrame = record
    BodySize: Integer;
    Body: AnsiString;
    Check: Byte;
  end;

function BuildFrame(const Text: string): TFrame;

implementation

uses FrameCheck;

function BuildFrame(const Text: string): TFrame;
begin
  Result.Body := AnsiString(Text);
  Result.BodySize := Length(Result.Body);
  Result.Check := XorCheck(PAnsiChar(Result.Body), Result.BodySize);
end;

end.
