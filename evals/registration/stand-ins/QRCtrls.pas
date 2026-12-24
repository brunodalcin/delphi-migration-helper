unit QRCtrls;

{ Stand-in, see QuickRpt.pas }

interface

uses
  Controls, DB;

type
  TQRLabel = class(TCustomControl);
  TQRSysData = class(TCustomControl);

  TQRDBText = class(TCustomControl)
  private
    FDataSet: TDataSet;
  public
    property DataSet: TDataSet read FDataSet write FDataSet;
  end;

implementation

end.
