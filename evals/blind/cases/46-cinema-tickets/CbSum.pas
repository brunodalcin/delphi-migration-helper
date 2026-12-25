unit CbSum;

interface

{ Sum of 32 bits over bytes: the low half adds the bytes, the high half adds the low halves }
function SumOfData(Data: PChar; Count: Integer): Cardinal;
function SumOfText(const S: string): Cardinal;

implementation

function SumOfData(Data: PChar; Count: Integer): Cardinal;
asm
        PUSH    EBX
        PUSH    ESI
        MOV     ESI, EAX
        MOV     ECX, EDX
        MOV     EAX, 1
        XOR     EBX, EBX
        TEST    ECX, ECX
        JLE     @Done
@Next:
        MOVZX   EDX, BYTE PTR [ESI]
        ADD     EAX, EDX
        ADD     EBX, EAX
        INC     ESI
        DEC     ECX
        JNZ     @Next
@Done:
        SHL     EBX, 16
        AND     EAX, 0FFFFH
        OR      EAX, EBX
        POP     ESI
        POP     EBX
end;

function SumOfText(const S: string): Cardinal;
begin
  Result := SumOfData(PChar(S), Length(S));
end;

end.
