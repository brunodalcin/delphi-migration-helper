unit SealedList;

interface

uses SysUtils, Classes;

type
  TSealedList = class(TStringList)
  private
    function Seal: Cardinal;
  public
    procedure SaveToStream(Stream: TStream); override;
    procedure OpenSealed(const FileName: string);
  end;

implementation

uses SettingTypes;

const
  Header = '[sealed settings]';
  SealMark = 'seal=';

function TSealedList.Seal: Cardinal;
var
  I, J: Integer;
  Line: string;
begin
  Result := 5381;
  for I := 0 to Count - 1 do
  begin
    Line := Strings[I];
    for J := 1 to Length(Line) do
      Result := ((Result and $3FFFFFF) * 33) xor Cardinal(Ord(Line[J]));
  end;
end;

procedure TSealedList.SaveToStream(Stream: TStream);

  procedure PutLine(const S: string);
  var
    Line: string;
  begin
    Line := S + #13#10;
    Stream.WriteBuffer(Line[1], Length(Line));
  end;

begin
  PutLine(Header);
  inherited SaveToStream(Stream);
  PutLine(SealMark + IntToHex(Seal, 8));
end;

procedure TSealedList.OpenSealed(const FileName: string);
var
  Mark: string;
begin
  LoadFromFile(FileName);
  if (Count < 2) or (Strings[0] <> Header) then
    raise ESettingsError.Create('Not a settings file');
  Mark := Strings[Count - 1];
  Delete(Count - 1);
  Delete(0);
  if Mark <> SealMark + IntToHex(Seal, 8) then
    raise ESettingsError.Create('The settings file was changed by hand');
end;

end.
