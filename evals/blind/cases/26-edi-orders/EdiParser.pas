unit EdiParser;

interface

uses EdiTypes, EdiSegment;

{ Splits an interchange into segments. The marks come from UNA, when the sender used it. }
procedure ParseInterchange(const Text: string; Segments: TEdiSegments; var Marks: TEdiMarks);

{ Puts the release character before the marks that are inside a text }
function Escaped(const Text: string; const Marks: TEdiMarks): string;

implementation

function Escaped(const Text: string; const Marks: TEdiMarks): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(Text) do
  begin
    if (Text[I] = Marks.Component) or (Text[I] = Marks.Element) or (Text[I] = Marks.Release) or
      (Text[I] = Marks.Segment) then
      Result := Result + Marks.Release;
    Result := Result + Text[I];
  end;
end;

procedure ReadMarks(const Text: string; var Position: Integer; var Marks: TEdiMarks);
begin
  Marks := DefaultMarks;
  if Copy(Text, 1, 3) <> 'UNA' then
    Exit;
  if Length(Text) < 9 then
    EdiFail('Segment UNA is not complete', []);
  Marks.Component := Text[4];
  Marks.Element := Text[5];
  Marks.Decimal := Text[6];
  Marks.Release := Text[7];
  Marks.Segment := Text[9];
  Position := 10;
end;

procedure ParseInterchange(const Text: string; Segments: TEdiSegments; var Marks: TEdiMarks);
var
  P: Integer;
  Part: string;
  Segment: TEdiSegment;
  Ch: Char;

  procedure FinishPart;
  begin
    if Segment = nil then
    begin
      Segment := Segments.Add(Part);
      if Length(Part) <> 3 then
        EdiFail('Invalid tag "%s"', [Part]);
    end
    else
      Segment.AddComponent(Segments.Pool.Store(Part));
    Part := '';
  end;

begin
  Segments.Clear;
  P := 1;
  ReadMarks(Text, P, Marks);
  Segment := nil;
  Part := '';
  while P <= Length(Text) do
  begin
    Ch := Text[P];
    Inc(P);
    if Ch = Marks.Release then
    begin
      if P > Length(Text) then
        EdiFail('The interchange ends after a release character', []);
      Part := Part + Text[P];
      Inc(P);
    end
    else if Ch = Marks.Segment then
    begin
      FinishPart;
      Segment := nil;
    end
    else if Ch = Marks.Element then
    begin
      FinishPart;
      Segment.AddElement;
    end
    else if Ch = Marks.Component then
      FinishPart
    else if (Segment = nil) and (Part = '') and (Ch <= ' ') then
      { line breaks between segments }
    else
      Part := Part + Ch;
  end;
  if (Segment <> nil) or (Part <> '') then
    EdiFail('The last segment has no end', []);
end;

end.
