# mac-pjeoffice

Instala no Mac o PJeOffice Pro, o assinador do CNJ usado para entrar e peticionar no PJe. Resolve o aviso "PJeOffice não instalado".

Baixa o programa do [site oficial](https://pjeoffice.trf3.jus.br/pjeoffice-pro/docs/index.html), confere, instala e testa se ele responde ao navegador. O PJeOffice Pro não faz parte deste repositório, e este projeto não tem vínculo com o CNJ ou os tribunais.

![Instalação no Terminal, do download ao diagnóstico](instalacao.gif)

## Antes

Se o seu certificado fica num token, instale primeiro o programa do fabricante. Para o token G&D (StarSign), use o [mac-token-gd](https://github.com/nopelabs/mac-token-gd).

Não precisa instalar Java: o PJeOffice Pro traz o dele.

## Instalar

No Terminal:

```sh
cd ~ &&
curl -fsSLO https://raw.githubusercontent.com/nopelabs/mac-pjeoffice/main/instalar-pjeoffice.sh &&
chmod +x instalar-pjeoffice.sh &&
./instalar-pjeoffice.sh
```

Requer uma conta de administrador. São cerca de 150 MB. Há versão para chip Apple e para Intel.

## Entrar no PJe

1. Deixe o PJeOffice Pro aberto. Ele fica na barra de menus, com o ícone do PJe.
2. Abra o PJe no navegador e escolha entrar com certificado digital.
3. **Edge e Chrome** pedem acesso a aplicativos ou à rede local. Clique em **Permitir**.
4. O PJeOffice pergunta se autoriza o site. Confira se é o endereço do tribunal e aceite.
5. Escolha o certificado e digite o PIN. Errar várias vezes seguidas bloqueia o token.

## Quando não funciona

```sh
./instalar-pjeoffice.sh diagnostico
```

| O que acontece | O que fazer |
| --- | --- |
| O PJe diz que o PJeOffice não está instalado, mas o diagnóstico passa | No Edge ou Chrome, clique no ícone à esquerda do endereço, permita o acesso a aplicativos ou à rede local e recarregue a página |
| O mesmo, no Safari | Tente pelo Edge ou Chrome. O Safari bloqueia uma das formas de um site falar com o PJeOffice |
| O certificado não aparece | Tire o token, espere 10 segundos, coloque de novo e atualize a lista. Se continuar, clique na roda dentada, certificado A3, **Busca automática** |

## Segurança

O PJeOffice Pro para Mac não tem assinatura digital, e por isso o macOS costuma bloqueá-lo. O instalador evita o bloqueio, mas antes confere, pelo SHA-256, se o arquivo é idêntico ao que estava no site do CNJ em 28/12/2026 (versão 2.5.16u). Se for diferente, não instala.

Depois de instalado, o PJeOffice Pro se atualiza sozinho, sem passar por este script.

Toda semana, o [vigia](.github/workflows/vigia.yml) compara a versão do instalador com a do site do CNJ. Se houver diferença, ele propõe a atualização, que só entra depois de revisada.

## Desinstalar

```sh
./instalar-pjeoffice.sh desinstalar
```

## Testado

| macOS | Mac | PJeOffice Pro | Situação |
| --- | --- | --- | --- |
| 27.3.1 | Apple | 2.5.16u | Funciona: entrada no PJe com token G&D. |
| 27.3 | Apple | 2.5.16u | Instala e abre em sistema limpo. Sem teste com token. |
| 26.6.2 | Apple | 2.5.16u | Instala e abre em sistema limpo. Sem teste com token. |
| 26.7.3 | Intel | 2.5.16u | Instala e abre. Sem teste com token. |
| 15.8.3 | Apple | 2.5.16u | Instala e abre. Sem teste com token. |

Ainda não foi testado no macOS 12 a 14.

## Licença

MIT, para o instalador. O PJeOffice Pro é do CNJ.
