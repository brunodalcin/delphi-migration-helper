unit HtGuests;

interface

uses Classes;

type
  TGuest = class
  private
    FName: string;
    FCountry: string;
    FPassport: string;
    FBirth: TDateTime;
  public
    constructor Create(const AName, ACountry, APassport: string; ABirth: TDateTime);
    function ShortName: string;
    function AgeOn(Day: TDateTime): Integer;
    property Name: string read FName;
    property Country: string read FCountry;
    property Passport: string read FPassport;
    property Birth: TDateTime read FBirth;
  end;

implementation

uses SysUtils, HtTypes;

constructor TGuest.Create(const AName, ACountry, APassport: string; ABirth: TDateTime);
begin
  inherited Create;
  if Trim(AName) = '' then
    raise EHotelError.Create('The guest needs a name');
  if Length(ACountry) <> 3 then
    raise EHotelError.CreateFmt('Country code with three letters expected, not "%s"', [ACountry]);
  FName := Trim(AName);
  FCountry := UpperCase(ACountry);
  FPassport := UpperCase(StringReplace(APassport, ' ', '', [rfReplaceAll]));
  FBirth := ABirth;
end;

{ "Keller, Jonas" stays; "Jonas Keller" turns into "Keller, J." }
function TGuest.ShortName: string;
var
  I: Integer;
begin
  Result := FName;
  if Pos(',', FName) > 0 then
    Exit;
  I := Length(FName);
  while (I > 0) and (FName[I] <> ' ') do
    Dec(I);
  if I > 1 then
    Result := Copy(FName, I + 1, Length(FName)) + ', ' + Copy(FName, 1, 1) + '.';
end;

function TGuest.AgeOn(Day: TDateTime): Integer;
var
  Y1, M1, D1, Y2, M2, D2: Word;
begin
  DecodeDate(FBirth, Y1, M1, D1);
  DecodeDate(Day, Y2, M2, D2);
  Result := Y2 - Y1;
  if (M2 < M1) or ((M2 = M1) and (D2 < D1)) then
    Dec(Result);
end;

end.
