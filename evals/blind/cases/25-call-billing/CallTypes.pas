unit CallTypes;

interface

uses SysUtils;

type
  ECallError = class(Exception);

  TCallKind = (ckLocal, ckNational, ckMobile, ckInternational, ckFree);

  TCall = class
  public
    Extension: string;
    Started: TDateTime;
    Seconds: Integer;
    Number: string;
    Trunk: Integer;
    { Filled in when the call is rated }
    Kind: TCallKind;
    Destination: string;
    Units: Integer;
    Cost: Currency;
    function Finished: TDateTime;
  end;

const
  KindNames: array[TCallKind] of string = ('Local', 'National', 'Mobile', 'International',
    'Free');

function DurationText(Seconds: Integer): string;
function StampText(Stamp: TDateTime): string;

implementation

function TCall.Finished: TDateTime;
begin
  Result := Started + Seconds / SecsPerDay;
end;

function DurationText(Seconds: Integer): string;
begin
  Result := Format('%.2d:%.2d:%.2d', [Seconds div 3600, Seconds div 60 mod 60, Seconds mod 60]);
end;

function StampText(Stamp: TDateTime): string;
var
  Year, Month, Day, Hour, Minute, Second, Milli: Word;
begin
  DecodeDate(Stamp, Year, Month, Day);
  DecodeTime(Stamp, Hour, Minute, Second, Milli);
  Result := Format('%.2d/%.2d/%.2d %.2d:%.2d', [Day, Month, Year mod 100, Hour, Minute]);
end;

end.
