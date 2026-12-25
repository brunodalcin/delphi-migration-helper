unit ScLetters;

interface

uses ScTypes, ScPupils;

type
  TLetterData = record
    School: string;
    Pupil: TPupil;
    Outcome: TOutcome;
    Average: Integer;
    Place: Integer;
    ClassSize: Integer;
    Remark: string;
  end;

{ The letter to the parents, an RTF document for the word processor }
function BuildLetter(const Data: TLetterData): string;

implementation

uses SysUtils, ScText;

const
  Header = '{\rtf1\ansi\ansicpg1252\deff0{\fonttbl{\f0 Arial;}}\f0\fs22 ';

{ RTF is plain ASCII: other characters are written with their code in Windows-1252. }
function Escape(const Text: string): string;
var
  I: Integer;
  Bytes: AnsiString;
begin
  Result := '';
  Bytes := AnsiString(Text);
  for I := 1 to Length(Bytes) do
    case Bytes[I] of
      '\', '{', '}':
        Result := Result + '\' + Char(Bytes[I]);
      #9:
        Result := Result + '\tab ';
      #32..#91, #93..#122, #124, #126:
        Result := Result + Char(Bytes[I]);
    else
      Result := Result + '\''' + LowerCase(IntToHex(Ord(Bytes[I]), 2));
    end;
end;

function Paragraph(const Text: string): string;
begin
  Result := Escape(Text) + '\par'#13#10;
end;

function Bold(const Text: string): string;
begin
  Result := '{\b ' + Escape(Text) + '}\par'#13#10;
end;

function PlaceSentence(const Data: TLetterData): string;
begin
  if Data.Place = 0 then
    Result := 'Some marks are missing, so there is no place in the class yet.'
  else
    Result := Format('Average %s, place %d of %d in the class.', [MarkText(Data.Average),
      Data.Place, Data.ClassSize]);
end;

function BuildLetter(const Data: TLetterData): string;
begin
  Result := Header + Bold(Data.School) + Paragraph('Dear ' + Data.Pupil.Parent + ',') +
    Paragraph('these are the results of ' + FirstName(Data.Pupil.Name) + ', class ' +
      Data.Pupil.Klass + '.') + Paragraph(PlaceSentence(Data)) +
    Bold(OutcomeNames[Data.Outcome]);
  if Data.Pupil.Absences > 0 then
    Result := Result + Paragraph(Format('Hours missed: %d', [Data.Pupil.Absences]));
  if Data.Remark <> '' then
    Result := Result + Paragraph(Data.Remark);
  Result := Result + '}';
end;

end.
