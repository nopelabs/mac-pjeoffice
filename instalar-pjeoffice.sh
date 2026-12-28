#!/bin/bash
#
# Instala no Mac o PJeOffice Pro, assinador usado para entrar e peticionar no PJe.
# Baixa direto do CNJ e confere o arquivo.
#
#   ./instalar-pjeoffice.sh               instala
#   ./instalar-pjeoffice.sh diagnostico   confere cada etapa, sem alterar nada
#   ./instalar-pjeoffice.sh desinstalar   remove o PJeOffice Pro
#   ./instalar-pjeoffice.sh ajuda         mostra as opções

# Sem pipefail: "grep -q" fecha o pipe cedo e faria uma busca bem-sucedida parecer falha.
set -u

# O PJeOffice Pro para Mac não tem assinatura digital. O que garante que o arquivo é o
# publicado pelo CNJ é o SHA-256, anotado aqui a partir do download oficial. Por isso o
# script só instala esta versão; depois, o próprio PJeOffice Pro se atualiza.
VERSAO="2.5.16u"
ORIGEM="https://pje-office.pje.jus.br/pro/pjeoffice-pro-v$VERSAO-mac"
SHA_a64="084214479d4ae9490a0838678f883b0ef25dd15004984d567704887cd3563500"
SHA_x64="d28bbbb91aa140f9b16f6665ab5fa03873242cd82882b93873332d0e99ed2cb5"

EQUIPE_AZUL="TDTHCUPYFR"         # Azul Systems, que fornece e assina o Java embutido
ID_APP="br.jus.cnj.pje.office"
PORTA=8800                       # onde o navegador procura o PJeOffice

DESTINO="/Applications"
APP="$DESTINO/pjeoffice-pro.app"
AJUSTES="$HOME/.pjeoffice-pro"
OUTRA_VERSAO="O CNJ pode ter publicado outra versão. Veja se este instalador foi atualizado em
https://github.com/nopelabs/mac-pjeoffice"

ACAO="instalar"
ARQUIVO=""
REINSTALAR=0

TMP=""
MONTADO=""
ANTERIOR=""


# --- Mensagens ---------------------------------------------------------------

if [ -t 1 ]; then
    N=$'\033[1m'; VERDE=$'\033[32m'; AMARELO=$'\033[33m'; VERMELHO=$'\033[31m'; Z=$'\033[0m'
else
    N=""; VERDE=""; AMARELO=""; VERMELHO=""; Z=""
fi

etapa() { printf '\n%s%s%s\n' "$N" "$*" "$Z"; }
ok()    { printf '  %s✓%s %s\n' "$VERDE" "$Z" "$*"; }
aviso() { printf '  %s!%s %s\n' "$AMARELO" "$Z" "$*"; }
falta() { printf '  %s✗%s %s\n' "$VERMELHO" "$Z" "$*"; }
erro()  { printf '\n%sErro:%s %s\n' "$VERMELHO" "$Z" "$*" >&2; exit 1; }

ajuda() {
    cat <<'FIM'
Uso: ./instalar-pjeoffice.sh [ação] [opções]

Ações
  instalar        instala o PJeOffice Pro (padrão)
  diagnostico     confere cada etapa, sem alterar nada
  desinstalar     remove o PJeOffice Pro e as configurações dele
  ajuda           mostra este texto

Opções de instalar
  --arquivo X.dmg     usa um arquivo já baixado do site oficial
  --reinstalar        instala de novo por cima; mantém as configurações
FIM
}

tem_terminal() { ( : < /dev/tty ) 2>/dev/null; }

perguntar() {
    local resposta=""
    printf '  %s ' "$1" > /dev/tty
    IFS= read -r resposta < /dev/tty || return 1
    printf '%s' "$resposta" | tr '[:upper:]' '[:lower:]'
}


# --- Limpeza -----------------------------------------------------------------

limpar() {
    [ -n "$MONTADO" ] && hdiutil detach "$MONTADO" -quiet -force 2>/dev/null
    # Instalação interrompida no meio da troca: volta a versão que estava lá.
    if [ -n "$ANTERIOR" ] && [ -d "$ANTERIOR" ] && [ ! -d "$APP" ]; then
        if ! como_admin mv "$ANTERIOR" "$APP"; then
            aviso "A versão anterior ficou guardada em $ANTERIOR"
            return
        fi
    fi
    [ -n "$TMP" ] && rm -rf "$TMP"
}
trap limpar EXIT
trap 'exit 130' INT TERM

# Um administrador grava em /Applications sem senha. O sudo é a segunda tentativa, para
# quando a cópia que está lá pertence a outro usuário.
como_admin() {
    "$@" 2>/dev/null && return
    echo "  O macOS precisa da sua senha para alterar $APP."
    sudo "$@"
}

exigir_administrador() {
    [ -w "$DESTINO" ] || erro "é preciso rodar numa conta de administrador do Mac.
O programa instalado serve para todas as contas do Mac."
}


# --- Consultas ---------------------------------------------------------------

id_do_app() {
    plutil -extract CFBundleIdentifier raw -o - "$1/Contents/Info.plist" 2>/dev/null
}

# O Java embutido é a única parte assinada do pacote.
java_valido() {
    codesign --verify --strict \
        -R="anchor apple generic and certificate leaf[subject.OU] = \"$EQUIPE_AZUL\"" \
        "$1/Contents/MacOS/jre/bin/java" 2>/dev/null
}

# Pergunta ao processador, porque num Terminal aberto com Rosetta o uname responde x86_64.
arquitetura() {
    if [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = "1" ]; then echo a64; else echo x64; fi
}

processos() {
    pgrep -u "$UID" -f "^(/bin/bash )?$APP/Contents/MacOS/|^[^ ]*jre/bin/java .*pjeoffice_home=$APP/"
}

respondendo() {
    curl -fs --noproxy '*' --max-time 3 -o /dev/null "http://127.0.0.1:$PORTA/pjeOffice/"
}

# O lsof só mostra os processos do próprio usuário. Porta aberta sem dono visível é de
# outro usuário do Mac.
porta_de_outro() {
    local dono
    nc -z 127.0.0.1 "$PORTA" 2>/dev/null || return 1
    dono=$(lsof -nP -iTCP:"$PORTA" -sTCP:LISTEN -Fp 2>/dev/null | sed -n 's/^p//p' | head -1)
    [ -z "$dono" ] || ! processos | grep -qx "$dono"
}

bibliotecas_do_token() {
    sed -n 's/^list\.a3=//p' "$AJUSTES/pjeoffice-pro.config" 2>/dev/null | tr '|;,' '\n' |
        sed 's/\\//g' | grep .
}


# --- Ações -------------------------------------------------------------------

fechar() {
    [ -n "$(processos)" ] || return 0
    processos | xargs kill 2>/dev/null
    for _ in $(seq 1 10); do [ -n "$(processos)" ] || return 0; sleep 1; done
    erro "feche o PJeOffice Pro e rode de novo."
}

abrir() {
    open "$APP" || erro "o macOS não abriu o PJeOffice Pro."
    for _ in $(seq 1 40); do respondendo && return 0; sleep 1; done
    return 1
}

# Recebe um app já conferido, dentro da pasta temporária.
trocar_app() {
    if [ -d "$APP" ]; then
        ANTERIOR="$TMP/anterior.app"
        como_admin mv "$APP" "$ANTERIOR" || erro "não consegui substituir a versão anterior."
    fi
    mv "$1" "$APP" || erro "não consegui gravar em $DESTINO."
    if [ -n "$ANTERIOR" ]; then
        como_admin rm -rf "$ANTERIOR" || aviso "Não consegui apagar a versão anterior, em $ANTERIOR"
        ANTERIOR=""
    fi
}

instalar() {
    local arq esperado pacote novo

    etapa "Sistema"
    arq=$(arquitetura)
    ok "macOS $(sw_vers -productVersion), $([ "$arq" = a64 ] && echo "chip Apple" || echo "Intel")"

    if [ -d "$APP" ]; then
        [ "$(id_do_app "$APP")" = "$ID_APP" ] || erro "$APP existe, mas não é o PJeOffice Pro."
        if [ "$REINSTALAR" -eq 0 ] && [ -z "$ARQUIVO" ]; then
            ok "PJeOffice Pro já instalado; ele se atualiza sozinho"
            abrir_e_conferir
            return
        fi
    fi
    exigir_administrador
    porta_de_outro && erro "outro programa já usa a porta $PORTA. Pode ser o PJeOffice antigo ou o de outro
usuário deste Mac. Feche-o e rode de novo."

    # No mesmo volume de /Applications, para a troca do app ser instantânea.
    TMP=$(mktemp -d /private/tmp/pjeoffice.XXXXXX) || erro "não consegui criar a pasta temporária."
    pacote="$TMP/pjeoffice.dmg"

    etapa "Arquivo"
    if [ -n "$ARQUIVO" ]; then
        # Confere e instala a mesma cópia, para o original não mudar no meio do caminho.
        cp "$ARQUIVO" "$pacote" || erro "não consegui ler $ARQUIVO"
    else
        echo "  Baixando o PJeOffice Pro $VERSAO do CNJ (cerca de 150 MB)"
        curl -fL -# --proto "=https" --retry 5 --retry-delay 2 --connect-timeout 15 \
            --speed-limit 1000 --speed-time 30 -o "$pacote" "${ORIGEM}_$arq.dmg" ||
            erro "o download falhou. Veja a internet e o espaço no disco e tente de novo.
$OUTRA_VERSAO"
    fi
    esperado=$SHA_x64
    [ "$arq" = "a64" ] && esperado=$SHA_a64
    [ "$(shasum -a 256 < "$pacote")" = "$esperado  -" ] ||
        erro "este não é o PJeOffice Pro $VERSAO para o seu Mac, ou foi alterado. Nada foi instalado.
$OUTRA_VERSAO"
    ok "Idêntico ao publicado pelo CNJ (SHA-256)"

    MONTADO="$TMP/imagem"
    mkdir "$MONTADO"
    hdiutil attach -quiet -nobrowse -readonly -noautoopen -mountpoint "$MONTADO" "$pacote" ||
        erro "não consegui abrir a imagem de disco."

    etapa "Instalação"
    fechar
    novo="$TMP/pjeoffice-pro.app"
    # Sem assinatura, o macOS bloquearia o app baixado pelo navegador. O arquivo já foi
    # conferido, então a cópia vai sem a marca de quarentena.
    ditto --noqtn "$MONTADO/pjeoffice-pro.app" "$novo" ||
        erro "não consegui copiar o PJeOffice Pro. Veja se há espaço no disco."
    trocar_app "$novo"
    ok "PJeOffice Pro em $APP"
    hdiutil detach "$MONTADO" -quiet 2>/dev/null && MONTADO=""

    abrir_e_conferir
}

abrir_e_conferir() {
    etapa "Abertura"
    if respondendo && [ -n "$(processos)" ]; then
        ok "PJeOffice Pro já estava aberto"
    else
        echo "  Abrindo o PJeOffice Pro..."
        abrir || aviso "Ele ainda não respondeu. Veja se há alguma janela dele esperando resposta."
    fi
    diagnosticar || return

    cat <<'FIM'

  Agora entre no PJe pelo navegador:
  - Edge e Chrome pedem acesso a aplicativos ou à rede local. Clique em Permitir.
    Se negar, o PJe diz que o PJeOffice não está instalado.
  - O PJeOffice pergunta se autoriza o site. Confira se é o do tribunal e aceite.
  - Deixe o PJeOffice Pro aberto enquanto usa o PJe.
FIM
}

diagnosticar() {
    local problemas=0 bibliotecas biblioteca achou=0

    etapa "Diagnóstico"
    ok "macOS $(sw_vers -productVersion), $(uname -m)"

    if [ ! -d "$APP" ]; then
        falta "PJeOffice Pro não instalado. Rode ./instalar-pjeoffice.sh"
        return 1
    fi
    if java_valido "$APP"; then
        ok "PJeOffice Pro instalado"
    else
        falta "Instalação incompleta ou alterada. Rode ./instalar-pjeoffice.sh --reinstalar"
        problemas=1
    fi

    if porta_de_outro; then
        falta "Outro programa usa a porta $PORTA, talvez o PJeOffice antigo ou o de outro usuário. Feche-o e abra o Pro"
        return 1
    fi
    if respondendo; then
        ok "Aberto e respondendo ao navegador"
    elif [ -n "$(processos)" ]; then
        falta "Aberto, mas sem responder. Feche e abra de novo"
        problemas=1
    else
        falta "Fechado. Abra o pjeoffice-pro, em Aplicativos, antes de entrar no PJe"
        problemas=1
    fi

    bibliotecas=$(bibliotecas_do_token)
    while IFS= read -r biblioteca; do
        [ -n "$biblioteca" ] && [ -f "$biblioteca" ] && achou=1
    done <<< "$bibliotecas"
    if [ "$achou" -eq 1 ]; then
        ok "Programa do token encontrado pelo PJeOffice"
    elif [ -n "$bibliotecas" ]; then
        falta "O programa do token mudou de lugar. No PJeOffice: roda dentada, certificado A3, Busca automática"
        problemas=1
    else
        aviso "Nenhum programa de token configurado. Normal para certificado A1.
    Para token, instale o programa do fabricante e abra o PJeOffice de novo"
    fi
    return "$problemas"
}

desinstalar() {
    etapa "Desinstalação"
    [ -d "$APP" ] || { ok "O PJeOffice Pro não está instalado"; return; }
    [ "$(id_do_app "$APP")" = "$ID_APP" ] || erro "$APP não é o PJeOffice Pro. Nada foi removido."
    exigir_administrador
    tem_terminal || erro "a desinstalação precisa de um terminal para confirmar."
    case "$(perguntar "Remover o PJeOffice Pro e as configurações dele? [s/n]")" in
        s|sim) ;;
        *) echo "  Nada foi removido."; return ;;
    esac
    fechar
    como_admin rm -rf "$APP" || erro "não consegui remover $APP."
    rm -rf "$AJUSTES" || aviso "Não consegui apagar $AJUSTES"
    ok "PJeOffice Pro removido"
}


# --- Início ------------------------------------------------------------------

principal() {
    while [ $# -gt 0 ]; do
        case "$1" in
            instalar|desinstalar) ACAO=$1 ;;
            diagnostico|diagnóstico) ACAO="diagnosticar" ;;
            ajuda|-h|--help) ajuda; exit 0 ;;
            --arquivo) [ $# -ge 2 ] || erro "faltou o caminho depois de --arquivo."; ARQUIVO=$2; shift ;;
            --reinstalar) REINSTALAR=1 ;;
            *) erro "opção desconhecida: $1. Veja ./instalar-pjeoffice.sh ajuda" ;;
        esac
        shift
    done

    [ "$(uname)" = "Darwin" ] || erro "este instalador é só para macOS."
    [ "$(id -u)" -ne 0 ] || erro "rode sem sudo. A senha é pedida só se for necessária."
    "$ACAO"
}

principal "$@"
