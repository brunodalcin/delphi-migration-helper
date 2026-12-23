unit FrameTypes;

interface

type
  TFrame = record
    BodySize: Integer;
    Body: string;
    Check: Byte;
  end;

function BuildFrame(const Text: string): TFrame;

implementation

uses FrameCheck;

function BuildFrame(const Text: string): TFrame;
begin
  Result.Body := Text;
  Result.BodySize := Length(Text);
  Result.Check := XorCheck(PChar(Text), Result.BodySize);
end;

end.
