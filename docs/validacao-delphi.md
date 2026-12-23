# Roteiro: validar no Delphi

**Feito em 23/12/2026 no Delphi 13 Community Edition,** com os números esperados nas quatro
execuções. Este roteiro serve para repetir a validação.

## Qual versão instalar

O plano era usar a versão 12. Em agosto de 2026 saiu a **Delphi 13 Community Edition**, e fontes
externas dizem que só a edição gratuita mais recente pode ser licenciada
([yoDEV](https://www.yodev.dev/t/delphi-13-community-edition-el-tier-gratuito-salta-tres-versiones-de-una/4393?tl=en),
[Ideas Awakened](https://ideasawakened.com/post/delphi-community-edition-5000-revenue-limit-explained)).
Instale a que a página oficial oferecer. Os projetos foram escritos para abrir na 12 e na 13, e o
resultado registra a versão do compilador usada (36 é a 12, 37 é a 13).

**Licença, segundo essas fontes:** uso gratuito por um ano, com limite de US$ 5.000 de receita anual.
O limite considera a receita da pessoa ou da empresa, não só a do projeto. Leia o texto oficial
antes de aceitar.

## Instalar

1. Abra a [página da Community Edition](https://www.embarcadero.com/products/delphi/starter) e
   faça o cadastro. Guarde a chave de licença, se ela for enviada.
2. Execute o instalador e informe a chave quando ele pedir.
3. Na escolha de plataformas, marque **Windows 32-bit** e **Windows 64-bit**. Android, iOS, macOS e
   Linux não são necessários.
4. Abra o Delphi uma vez para concluir o registro.

## Rodar

São dois projetos na pasta `delphi`, cada um rodado em 32 e 64 bits:

| Projeto | Código | Win32 | Win64 |
|---|---|---|---|
| `Migrated.dproj` | Migrado | 20 de 20 | 20 de 20 |
| `Legacy.dproj` | Antigo, sem mudança | 5 de 20 | 0 de 20, com 1 pulado |

Os números foram iguais no Free Pascal e no Delphi 13. O importante no `Migrated` é dar 20 de 20. No `Legacy`, o
esperado é falhar em 64 bits, o que confirma que as armadilhas são reais. Em 32 bits o número pode
variar.

Para cada projeto:

1. Abra com **File > Open Project**. Se o Delphi oferecer atualizar o projeto, aceite.
2. No painel de projetos, em **Target Platforms**, dê dois cliques em **Windows 32-bit**.
3. Compile com **Shift+F9** e rode sem o depurador com **Ctrl+Shift+F9**.
4. Espere a mensagem `Press Enter to close` e aperte Enter.
5. Repita com **Windows 64-bit**.

Se o Delphi perguntar se quer salvar o projeto ao fechar, pode responder que não.

Cada execução grava um arquivo em `delphi/results`, por exemplo `Migrated-Win64.txt`. No fim devem
existir quatro. Se algum projeto não compilar, copie as mensagens do painel **Messages**: um erro
de compilação também é um resultado do estudo.

## Se o projeto não abrir

Os arquivos `.dproj` abriram no Delphi 13, mas não foram testados na 12. Se um deles não abrir, apague-o e
abra o `.dpr` de mesmo nome: o Delphi cria outro. Depois, clique com o botão direito em **Target
Platforms**, escolha **Add Platform** e adicione o Windows 64-bit.

## O que isto prova

- Prova que as 20 soluções compilam e se comportam bem no Delphi usado.
- Não prova nada sobre telas nem sobre sistemas reais. Essa é a etapa seguinte.
- No caso `h10`, o Free Pascal também detecta escrita além do fim do bloco. No Delphi, o teste não
  faz essa verificação.
