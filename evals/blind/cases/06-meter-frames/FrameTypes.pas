unit FrameTypes;

interface

uses SysUtils;

const
  FrameSync = $55AA;
  MaxText = 200;
  kReading = 1;
  kAlarm = 2;
  kNote = 3;

type
  EFrameError = class(Exception);

  PFrameHead = ^TFrameHead;
  TFrameHead = packed record
    Sync: Word;
    Kind: Byte;
    TextSize: Byte;
    Serial: Cardinal;
  end;

  PCardinalValue = ^Cardinal;

  TFrameBuffer = array[0..SizeOf(TFrameHead) + MaxText + SizeOf(Cardinal) - 1] of Byte;

function KindName(Kind: Byte): string;

implementation

function KindName(Kind: Byte): string;
begin
  case Kind of
    kReading: Result := 'reading';
    kAlarm: Result := 'alarm';
    kNote: Result := 'note';
  else
    Result := 'kind ' + IntToStr(Kind);
  end;
end;

end.
