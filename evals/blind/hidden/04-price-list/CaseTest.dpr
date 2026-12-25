program CaseTest;
{$APPTYPE CONSOLE}
uses SysUtils, TestKit, PriceList;
const
  A = '7891000315507';
  B = '7894900011517';
  { barcode|description|price|date with the accents in Windows-1252 }
  Input = '373839313030303331353530377C436166E920546F727261646F2045737065636961' +
    '6C203530306720C96D626172207C312E3233342C35307C30352F30332F323030340D0A' +
    '373839343930303031313531377C526566726967657261' +
    '6E74657C342C39397C33312F31322F323030330D0A';
  OldCache = '50524331020000000D373839313030303331353530372000436166E920546F727261646F20457370' +
    '656369616C203530306720C96D626172A85EBC0000000000000000006094E2400D37383934393030' +
    '3031313531370C005265667269676572616E7465ECC200000000000000000000408CE240';
var
  TagA: string;
begin
  TagA := 'CAF' + Txt([$C9]) + ' TORRADO ESPECIA / R$ 1.234,50 / 05/03/2004';
  WriteHex('in.txt', Input);
  ImportPrices('in.txt');
  Check(PriceCount = 2, 'number of products');
  Check(PriceOf(A) = 1234.5, 'price with thousands');
  Check(PriceOf(B) = 4.99, 'price');
  Check(ShelfTag(A) = TagA, 'long tag');
  Check(ShelfTag(B) = 'REFRIGERANTE / R$ 4,99 / 31/12/2003', 'short tag');
  SaveCache('new.prc');
  Check(ReadHex('new.prc') = OldCache, 'cache bytes');
  WriteHex('old.prc', OldCache);
  ClearPrices;
  LoadCache('old.prc');
  Check(PriceCount = 2, 'number of products from old cache');
  Check(ShelfTag(A) = TagA, 'tag from old cache');
  Writeln('PASS');
end.
