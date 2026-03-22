#!/bin/bash
# HWP 5.0 → PDF 변환 스크립트
# 필요 환경: WSL (Ubuntu) + LibreOffice + libreoffice-h2orestart + pyhwp
# 사용법: bash hwp5_to_pdf.sh /변환할/폴더/경로

SRC_DIR="${1:-$(pwd)}"
PWFAIL="$SRC_DIR/pwfail.txt"
FAILLOG="$SRC_DIR/fail_log.txt"
VERIFYLOG="$SRC_DIR/verify_log.txt"
TIMEOUT=60
COUNT=0

echo "=== HWP 5.0 → PDF 변환 시작: $(date) ==="
echo "대상 폴더: $SRC_DIR"

# 기존 PDF 파일명 목록 생성 (중복 스킵용)
echo "기존 PDF 목록 생성 중..."
PDF_LIST=$(mktemp)
find "$SRC_DIR" -iname "*.pdf" -print0 | xargs -0 -I{} basename "{}" .pdf | tr '[:upper:]' '[:lower:]' | sort > "$PDF_LIST"
echo "PDF 목록 완료: $(wc -l < $PDF_LIST)개"

find "$SRC_DIR" -iname "*.hwp" -print0 | while IFS= read -r -d '' hwp_file; do
    pdf_file="${hwp_file%.*}.pdf"
    base_name=$(basename "$hwp_file" .hwp | tr '[:upper:]' '[:lower:]')
    base_name_upper=$(basename "$hwp_file" .HWP | tr '[:upper:]' '[:lower:]')

    # 같은 폴더 PDF 있으면 스킵
    if [ -f "$pdf_file" ]; then
        continue
    fi

    # 다른 폴더에도 있으면 스킵
    if grep -qx "$base_name" "$PDF_LIST" 2>/dev/null || grep -qx "$base_name_upper" "$PDF_LIST" 2>/dev/null; then
        echo "[스킵] $(basename "$hwp_file")"
        continue
    fi

    # HWP 5.0 헤더 확인 (d0cf11e0 = OLE2 형식)
    header=$(xxd -l 4 "$hwp_file" 2>/dev/null | awk '{print $2$3}')
    if [ "$header" != "d0cf11e0" ]; then
        echo "[HWP3.0 스킵] $(basename "$hwp_file")"
        continue
    fi

    # 암호 파일 확인
    if python3 - "$hwp_file" << 'PYEOF' 2>/dev/null
import sys
try:
    from hwp5.filestructure import Hwp5File
    f = Hwp5File(sys.argv[1])
    list(f)
except Exception as e:
    if 'encrypt' in str(e).lower() or 'password' in str(e).lower():
        sys.exit(1)
sys.exit(0)
PYEOF
    then
        :
    else
        echo "[암호파일] $(basename "$hwp_file")"
        echo "$hwp_file" >> "$PWFAIL"
        continue
    fi

    # 변환 실행
    outdir=$(dirname "$hwp_file")
    timeout $TIMEOUT libreoffice --headless --convert-to pdf "$hwp_file" --outdir "$outdir" 2>/dev/null
    exit_code=$?
    COUNT=$((COUNT + 1))

    if [ $exit_code -eq 124 ]; then
        echo "[타임아웃 $COUNT] $(basename "$hwp_file")"
        echo "$hwp_file" >> "$FAILLOG"
        pkill -f soffice 2>/dev/null
        sleep 2
        continue
    fi

    # PDF 생성 검증 (1KB 이상이면 성공)
    if [ -f "$pdf_file" ] && [ "$(stat -c%s "$pdf_file")" -gt 1024 ]; then
        echo "[OK $COUNT] $(basename "$pdf_file")"
        echo "$pdf_file" >> "$VERIFYLOG"
        echo "$base_name" >> "$PDF_LIST"
    else
        echo "[실패 $COUNT] $(basename "$hwp_file")"
        echo "$hwp_file" >> "$FAILLOG"
        rm -f "$pdf_file"
    fi

    # 3000개마다 LibreOffice 프로세스 정리
    if [ $((COUNT % 3000)) -eq 0 ]; then
        echo "=== $COUNT 개 완료, 프로세스 정리 ==="
        pkill -f soffice 2>/dev/null
        sleep 3
    fi
done

rm -f "$PDF_LIST"
echo "=== 완료: $(date) ==="
