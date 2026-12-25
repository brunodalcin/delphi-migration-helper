unit RepTypes;

interface

uses SysUtils;

type
  EReportError = class(Exception);

  TFieldKind = (fkText, fkInteger, fkNumber, fkDate);

  TBandKind = (bkTitle, bkHeader, bkDetail, bkGroup, bkTotal, bkFooter);

  TLineStyle = (lsNormal, lsBold, lsCondensed);

const
  BandNames: array[TBandKind] of string = ('TITLE', 'HEADER', 'DETAIL', 'GROUP', 'TOTAL',
    'FOOTER');
  FieldLetters: array[TFieldKind] of Char = ('S', 'I', 'N', 'D');

function IsLetter(Ch: Char): Boolean;
function IsDigit(Ch: Char): Boolean;

implementation

function IsLetter(Ch: Char): Boolean;
begin
  Result := (Ch >= 'A') and (Ch <= 'Z') or (Ch >= 'a') and (Ch <= 'z') or (Ch = '_');
end;

function IsDigit(Ch: Char): Boolean;
begin
  Result := (Ch >= '0') and (Ch <= '9');
end;

end.
