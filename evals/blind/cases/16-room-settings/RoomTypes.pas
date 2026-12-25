unit RoomTypes;

interface

uses SysUtils, Classes;

type
  ERoomError = class(Exception);

  TRoomKind = (rkSingle, rkDouble, rkFamily, rkSuite);
  TSmoking = (smForbidden, smAllowed);
  TExtra = (exBalcony, exSafe, exBathtub, exKitchen);
  TExtras = set of TExtra;

  TRoom = class(TPersistent)
  private
    FNumber: Integer;
    FTitle: string;
    FWing: Char;
    FFloor: Integer;
    FKind: TRoomKind;
    FExtras: TExtras;
    FRate: Double;
    FSmoking: TSmoking;
    FRemark: string;
  public
    constructor Create(ANumber: Integer);
    property Number: Integer read FNumber;
  published
    property Title: string read FTitle write FTitle;
    property Wing: Char read FWing write FWing;
    property Floor: Integer read FFloor write FFloor;
    property Kind: TRoomKind read FKind write FKind;
    property Extras: TExtras read FExtras write FExtras;
    property Rate: Double read FRate write FRate;
    property Smoking: TSmoking read FSmoking write FSmoking;
    property Remark: string read FRemark write FRemark;
  end;

implementation

constructor TRoom.Create(ANumber: Integer);
begin
  inherited Create;
  if ANumber <= 0 then
    raise ERoomError.CreateFmt('Invalid room number %d', [ANumber]);
  FNumber := ANumber;
  FFloor := ANumber div 100;
  FWing := 'A';
end;

end.
