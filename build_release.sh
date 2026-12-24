#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
#
# Полная сборка GrapheneOS для Pixel 8 (shiba):
#   repo sync -> adevtool -> сборка -> подпись -> проверка -> папка с релизом
#
# Всё находится внутри main(): repo sync может обновить и сам этот файл.

usage() {
    cat <<'EOF'
Использование: build_release.sh [параметры]

  --no-sync     не обновлять исходники (собрать то, что лежит на диске)
  --no-sign     только собрать, без подписи и папки релиза
  --sign-only ПАПКА  не собирать, а подписать готовую сборку из папки unsigned-НОМЕР
                (файлы shiba-target_files.zip и shiba-otatools.zip)
  --out ПАПКА   куда складывать релизы (по умолчанию /mnt/build/graphene-releases)
  -h, --help    эта справка

Пароль от ключей спрашивается один раз в самом начале.
EOF
}

main() {
    set -o pipefail
    local DEVICE=shiba BRANCH=17-qpr2-murikbmx
    local TREE=${TREE:-/mnt/build/graphene}
    local OUT_ROOT=/mnt/build/graphene-releases
    local NODE=/mnt/build/tools/node/bin
    local SYNC=1 SIGN=1 READY=

    while [[ $# -gt 0 ]]; do
        case $1 in
            --no-sync) SYNC=0 ;;
            --no-sign) SIGN=0 ;;
            --sign-only) shift; READY=$(realpath -e "${1:?}") || return 1; SYNC=0 ;;
            --out) shift; OUT_ROOT=${1:?} ;;
            -h|--help) usage; return 0 ;;
            *) echo "Неизвестный параметр: $1" >&2; usage; return 1 ;;
        esac
        shift
    done

    step() { STEP=$1; printf '\n\033[1;34m[%s] == %s\033[0m\n' "$(date +%H:%M:%S)" "$1"; }
    die() { printf '\n\033[1;31mОШИБКА (%s): %s\033[0m\n' "$STEP" "$1" >&2; exit 1; }

    local STEP="подготовка" START=$SECONDS
    cd "$TREE" || die "нет папки $TREE"
    export PATH=$NODE:$HOME/bin:$PATH
    export LC_ALL=C.UTF-8
    # Без ccache, даже если он включён в .bashrc: out собран без него, а смена
    # этих переменных меняет команды компиляции и пересобирает почти всё.
    unset USE_CCACHE CCACHE_EXEC
    local JDK=$TREE/prebuilts/jdk/jdk25/linux-x86/bin
    local KEYS=$TREE/keys/$DEVICE
    local OPENSSL=$TREE/prebuilts/build-tools/linux-x86/bin/openssl

    exec 9> "$TREE/.build_release.lock"
    flock -n 9 || die "сборка уже запущена"

    # ---------------------------------------------------------------- проверки
    step "Проверки"
    local c
    for c in repo node yarn git curl unzip zip lz4 python3; do
        command -v $c > /dev/null || die "не найдена программа: $c"
    done
    local free
    free=$(df --output=avail -BG "$TREE" | tail -1 | tr -dc 0-9)
    echo "Свободно на диске: ${free} ГБ"
    [[ $free -ge 60 ]] || die "нужно хотя бы 60 ГБ свободного места"

    if [[ $SIGN = 1 ]]; then
        [[ -f $KEYS/avb.pem && -f $KEYS/releasekey.pk8 ]] || die "нет ключей в $KEYS"
        [[ -x $JDK/java ]] || die "нет Java в $JDK"
        read -rsp "Пароль от ключей подписи: " KEY_PASSWORD; echo
        password=$KEY_PASSWORD "$OPENSSL" pkey -in "$KEYS/avb.pem" -passin env:password -noout 2> /dev/null \
            || die "неверный пароль"
        echo "Пароль верный"
    fi

    # ---------------------------------------------------------------- исходники
    if [[ $SYNC = 1 ]]; then
        step "Проверка незапушенных изменений"
        # repo sync переключит проекты на версии с GitHub, локальная работа
        # не должна незаметно выпасть из сборки.
        local p bad=0 have want
        while read -r p; do
            [[ -d $p ]] || continue
            if [[ -n $(git -C "$p" status --porcelain) ]]; then
                echo "  $p: есть незакоммиченные изменения"; bad=1
            fi
            want=$(git ls-remote "https://github.com/lineageuser/$(project_name "$p")" "refs/heads/$BRANCH" | cut -f1)
            [[ -n $want ]] || die "$p: не удалось узнать состояние форка на GitHub"
            # И ветка, и текущий HEAD: после repo sync работа идёт без ветки.
            for have in $(git -C "$p" rev-parse -q --verify HEAD; git -C "$p" rev-parse -q --verify "refs/heads/$BRANCH"); do
                [[ $have != "$want" ]] || continue
                git -C "$p" fetch -q "https://github.com/lineageuser/$(project_name "$p")" "$BRANCH" || die "$p: git fetch"
                # подходит, если коммит уже есть на GitHub (форк мог уйти вперёд)
                git -C "$p" merge-base --is-ancestor "$have" FETCH_HEAD \
                    || { echo "  $p: есть незапушенные коммиты (${have:0:10})"; bad=1; }
            done
        done < <(our_projects)
        [[ $bad = 0 ]] || die "закоммитьте и запушьте изменения или запустите с --no-sync"
        echo "Всё запушено"

        step "repo sync"
        repo sync -c -d -j8 --no-clone-bundle --fail-fast || {
            echo "Повтор через минуту (Google ограничивает частоту запросов)"; sleep 60
            repo sync -c -d -j4 --no-clone-bundle || die "repo sync не завершился"
        }
    fi

    if [[ -n $READY ]]; then
        [[ $SIGN = 1 ]] || die "--sign-only и --no-sign несовместимы"
        step "Готовая сборка: $READY"
        local z
        for z in target_files otatools; do [[ -s $READY/$DEVICE-$z.zip ]] || die "нет файла $READY/$DEVICE-$z.zip"; done
        # Номер берётся из самой сборки, иначе он разойдётся с прошивкой
        BUILD_NUMBER=$(unzip -p "$READY/$DEVICE-target_files.zip" SYSTEM/build.prop | sed -n 's/^ro.build.version.incremental=//p')
        [[ $BUILD_NUMBER =~ ^[0-9]{10}$ ]] || die "не определить номер сборки"
        [[ ! -e $OUT_ROOT/$BUILD_NUMBER ]] || die "$OUT_ROOT/$BUILD_NUMBER уже есть"
        local LOGS=$OUT_ROOT/logs
        mkdir -p "$LOGS" "releases/$BUILD_NUMBER" || die "не создать папки"
        cp "$READY/$DEVICE-target_files.zip" "$READY/$DEVICE-otatools.zip" "releases/$BUILD_NUMBER/" || die "копирование"
        echo "Номер сборки: $BUILD_NUMBER"
    else
    # Номер и дата задаются явно: иначе envsetup возьмёт их от прошлой сборки
    # и обновление не установится поверх неё.
    local n=0
    BUILD_DATETIME=$(date -u +%s)
    while BUILD_NUMBER=$(date -u -d "@$BUILD_DATETIME" +%Y%m%d)$(printf %02d $n)
          [[ -e $TREE/releases/$BUILD_NUMBER || -e $OUT_ROOT/$BUILD_NUMBER ]]; do n=$((n + 1)); done
    export BUILD_DATETIME BUILD_NUMBER
    local LOGS=$OUT_ROOT/logs
    mkdir -p "$LOGS" || die "не создать $LOGS"
    local LOG=$LOGS/build-$BUILD_NUMBER.log
    echo "Номер сборки: $BUILD_NUMBER"

    # ---------------------------------------------------------------- adevtool
    step "adevtool: файлы Pixel 8 из заводского образа"
    yarn install --frozen-lockfile --cwd vendor/adevtool > "$LOGS/yarn-$BUILD_NUMBER.log" 2>&1 \
        || die "yarn install, лог: $LOGS/yarn-$BUILD_NUMBER.log"
    local check=vendor/google_devices/$DEVICE/adevtool-version-check.mk
    if [[ -f $check ]] && grep -q "$(git -C vendor/adevtool rev-parse HEAD)" "$check"; then
        echo "Уже актуально, пропускаю"
    else
        echo "Идёт генерация (10-20 минут), лог: $LOGS/adevtool-$BUILD_NUMBER.log"
        vendor/adevtool/bin/run generate-all -d $DEVICE > "$LOGS/adevtool-$BUILD_NUMBER.log" 2>&1 \
            || { tail -15 "$LOGS/adevtool-$BUILD_NUMBER.log"; die "adevtool"; }
    fi

    # ---------------------------------------------------------------- сборка
    step "Сборка прошивки"
    echo "Лог: $LOG"
    set +o pipefail
    source build/envsetup.sh > /dev/null
    lunch $DEVICE-cur-user > /dev/null || die "lunch"
    set -o pipefail
    [[ $TARGET_PRODUCT = "$DEVICE" ]] || die "lunch выбрал $TARGET_PRODUCT"
    m target-files-package otatools-package 2>&1 9>&- | tee "$LOG" \
        | grep --line-buffered -E '^FAILED|: error:|build completed|failed to build|^\[ *[0-9]*[05]% [0-9]*[05]00/'
    if [[ ${PIPESTATUS[0]} -ne 0 ]]; then
        grep -m5 -A15 '^FAILED' "$LOG" | cut -c1-400
        die "сборка не удалась, полный лог: $LOG"
    fi
    [[ $SIGN = 1 ]] || { step "Готово за $(elapsed $((SECONDS - START))) (без подписи)"; return 0; }

    # ---------------------------------------------------------------- подпись
    step "Подготовка релиза"
    script/finalize.sh || die "finalize.sh"
    fi # READY

    step "Подпись"
    local SIGN_LOG=$LOGS/sign-$BUILD_NUMBER.log
    # Временные файлы подписи (15-25 ГБ) на RAID0, а не в /tmp на NVMe
    local SIGN_TMP=/mnt/build/tmp
    mkdir -p "$SIGN_TMP" || die "не создать $SIGN_TMP"
    echo "Лог: $SIGN_LOG"
    # Отдельный чистый процесс. Пароль идёт через stdin, чтобы не попасть в список процессов.
    env -i HOME="$HOME" USER="$USER" LANG=C.UTF-8 TMPDIR="$SIGN_TMP" PATH="$JDK:$NODE:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
        bash -c 'IFS= read -r password; export password; exec bash script/generate-release.sh "$@"' _ \
        $DEVICE "$BUILD_NUMBER" <<< "$KEY_PASSWORD" > "$SIGN_LOG" 2>&1 \
        || { tail -20 "$SIGN_LOG"; die "подпись не удалась, лог: $SIGN_LOG"; }
    unset KEY_PASSWORD

    # ---------------------------------------------------------------- проверка
    step "Проверка релиза"
    local REL=$TREE/releases/$BUILD_NUMBER/release-$DEVICE-$BUILD_NUMBER
    local TF=$REL/$DEVICE-target_files.zip
    local INSTALL=$DEVICE-install-$BUILD_NUMBER.zip OTA=$DEVICE-ota_update-$BUILD_NUMBER.zip
    local f TMP
    for f in "$INSTALL" "$OTA" "$DEVICE-target_files.zip"; do [[ -s $REL/$f ]] || die "нет файла $f"; done
    TMP=$(mktemp -d -p "$SIGN_TMP") || die "mktemp"
    unzip -qjo "$TF" IMAGES/vbmeta.img BOOT/kernel SYSTEM/build.prop -d "$TMP" || die "не распаковать target_files"
    local info
    info=$(PATH=$REL/bin:$PATH avbtool info_image --image "$TMP/vbmeta.img")
    [[ $info = *"$(sha1sum < "$KEYS/avb_pkmd.bin" | cut -d' ' -f1)"* ]] || die "vbmeta подписан не вашим ключом"
    echo "Загрузочный ключ: верный"
    info=$(PATH=$JDK:$REL/bin:$PATH check_ota_package_signature "$KEYS/releasekey.x509.pem" "$REL/$OTA" 2>&1)
    [[ $info = *"Payload signatures VERIFIED"* ]] || die "подпись OTA неверна"
    echo "Подпись обновления: верная"
    cmp -s "$TMP/kernel" device/google/pixel-kernels/6.18/grapheneos/shusky/Image.lz4 || die "в образе не наше ядро"
    local KERNEL PATCH
    KERNEL=$(lz4 -dc "$TMP/kernel" 2> /dev/null | strings | grep -m1 '^Linux version' | cut -d' ' -f3)
    echo "Ядро: $KERNEL"
    PATCH=$(sed -n 's/^ro.build.version.security_patch=//p' "$TMP/build.prop")
    grep -q "^ro.build.tags=release-keys" "$TMP/build.prop" || die "в прошивке остались тестовые ключи"
    rm -rf "$TMP"

    # ---------------------------------------------------------------- папка релиза
    step "Папка релиза"
    local DST=$OUT_ROOT/$BUILD_NUMBER
    mkdir "$DST" || die "не создать $DST"
    mv "$REL/$INSTALL" "$REL/$OTA" "$DST/" || die "перенос файлов"
    mv "$TF" "$DST/$DEVICE-target_files-$BUILD_NUMBER.zip" || die "перенос target_files"
    cp "$KEYS/avb_pkmd.bin" "$DST/"
    repo manifest -r -o "$DST/manifest-$BUILD_NUMBER.xml" > /dev/null 2>&1 || echo "Не удалось сохранить манифест"
    (cd "$DST" && sha256sum ./*.zip avb_pkmd.bin | sed 's# \./# #' > SHA256SUMS) || die "sha256sum"
    write_readme > "$DST/ПРОЧТИ.txt"
    # Временное этой же сборки: неподписанные файлы и распакованные инструменты.
    rm -rf "${TREE:?}/releases/${BUILD_NUMBER:?}"

    printf '\n\033[1;32mГОТОВО за %s\033[0m\n%s\n' "$(elapsed $((SECONDS - START)))" "$DST"
    ls -lh "$DST" | tail -n +2
}

elapsed() { printf '%d ч %02d мин' $(($1 / 3600)) $(($1 % 3600 / 60)); }

# Пути проектов, которые в манифесте берутся из форков lineageuser (до первого repo sync в манифесте ещё murikbmx)
our_projects() { sed -n 's/.*<project .*path="\([^"]*\)".*remote="\(lineageuser\|murikbmx\)".*/\1/p' .repo/manifests/default.xml; }
project_name() { grep -F " path=\"$1\"" .repo/manifests/default.xml | sed 's/.* name="\([^"]*\)".*/\1/'; }

write_readme() {
    cat <<EOF
GrapheneOS для Pixel 8 (shiba), своя сборка $BUILD_NUMBER
Собрано: $(date '+%Y-%m-%d %H:%M')
Ядро: $KERNEL
Патч безопасности: $PATCH

ФАЙЛЫ
  $INSTALL
      Первая установка. СТИРАЕТ ВСЕ ДАННЫЕ на телефоне.
  $OTA
      Обновление уже установленной своей сборки, данные сохраняются.
  $DEVICE-target_files-$BUILD_NUMBER.zip
      Для телефона не нужен. Из него делаются маленькие обновления (delta).
  avb_pkmd.bin
      Открытая часть ключа загрузки, для установки уже есть внутри архива.
  manifest-$BUILD_NUMBER.xml
      Точные версии всех исходников этой сборки.
  SHA256SUMS
      Проверка файлов: sha256sum -c SHA256SUMS

ПЕРВАЯ УСТАНОВКА (загрузчик должен быть разблокирован)
  1. unzip $INSTALL && cd ${INSTALL%.zip}
  2. Выключить телефон, зажать «громкость вниз» + питание, подключить USB.
  3. fastboot devices        (должен появиться серийный номер)
  4. bash flash-all.sh       (не отключать кабель до конца)
  5. На телефоне выбрать Start.

ОБНОВЛЕНИЕ БЕЗ СТИРАНИЯ
  1. Fastboot Mode > Recovery Mode. Если на экране робот: удерживая питание,
     один раз нажать «громкость вверх».
  2. Apply update from ADB.
  3. adb sideload $OTA
  4. Reboot system now.

Загрузчик не блокировать, пока сборка не проверена.
EOF
}

main "$@"
exit
