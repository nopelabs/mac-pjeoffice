# mac-pjeoffice

Instala no Mac o PJeOffice Pro, o assinador do CNJ usado para entrar e peticionar no PJe. Resolve o aviso "PJeOffice não instalado".

Baixa o programa do [site oficial](https://pjeoffice.trf3.jus.br/pjeoffice-pro/docs/index.html), confere, instala e testa se ele responde ao navegador. O PJeOffice Pro não faz parte deste repositório, e este projeto não tem vínculo com o CNJ ou os tribunais.

## Antes

Se o seu certificado fica num token, instale primeiro o programa do fabricante. Para o token G&D (StarSign), use o [mac-token-gd](https://github.com/nopelabs/mac-token-gd).

Não precisa instalar Java: o PJeOffice Pro traz o dele.

## Instalar

No Terminal:

```sh
cd ~/Downloads
curl -fsSLO https://raw.githubusercontent.com/nopelabs/mac-pjeoffice/main/instalar-pjeoffice.sh
chmod +x instalar-pjeoffice.sh
./instalar-pjeoffice.sh
```

Funciona em Macs com chip Apple e Intel. São cerca de 150 MB.

## Entrar no PJe

1. Deixe o PJeOffice Pro aberto. Ele fica na barra de menus, com o ícone de uma pena.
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

O PJeOffice Pro para Mac não tem assinatura digital, e por isso o macOS costuma bloqueá-lo. O instalador evita o bloqueio, mas antes confere se o arquivo é idêntico, pelo SHA-256, ao que estava no site do CNJ em 28/12/2026 (versão 2.5.16u).

Se o CNJ publicar uma versão mais nova, o script avisa que não tem como conferi-la e pergunta se deve continuar.

Depois de instalado, o PJeOffice Pro se atualiza sozinho, sem passar por este script.

## Desinstalar

```sh
./instalar-pjeoffice.sh desinstalar
```

## Testado

| macOS | Mac | PJeOffice Pro | Situação |
| --- | --- | --- | --- |
| 27.3.1 | Apple | 2.5.16u | Instala, abre, encontra o SafeSign e responde ao navegador. Falta testar a entrada no PJe. |

Ainda não foi testado em Mac com Intel.

## Licença

MIT, para o instalador. O PJeOffice Pro é do CNJ.
