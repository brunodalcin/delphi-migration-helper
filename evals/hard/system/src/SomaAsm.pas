unit SomaAsm;

interface

function SomaRotativa(Dados: Pointer; Tamanho: Integer): Cardinal;

implementation

function SomaRotativa(Dados: Pointer; Tamanho: Integer): Cardinal;
asm
  push ebx
  mov  ecx, edx
  mov  edx, eax
  xor  eax, eax
  test ecx, ecx
  jz   @fim
@laco:
  rol  eax, 5
  movzx ebx, byte ptr [edx]
  xor  eax, ebx
  inc  edx
  dec  ecx
  jnz  @laco
@fim:
  pop  ebx
end;

end.
