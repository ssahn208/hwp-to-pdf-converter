# HWP to PDF Batch Converter
# HWP 파일 일괄 PDF 변환 도구
# 아래아한글 파일 일괄 PDF 변환 도구

> Convert large archives of HWP (Hangul Word Processor) files to PDF using WSL + LibreOffice + Hancom Office COM automation.
>
> WSL + LibreOffice + 한컴오피스 COM 자동화를 이용한 대량 HWP → PDF 일괄 변환 도구

---

## 배경 / Background

한글(HWP) 파일은 두 가지 형식이 존재합니다.

HWP files come in two distinct formats:

| 형식 / Format | 헤더 / Header | 변환 도구 / Tool |
|--------------|--------------|-----------------|
| HWP 5.0+ (OLE2) | `d0cf11e0` | LibreOffice (WSL) |
| HWP 3.0 이하 / and below | `48575020` ("HWP ") | 한컴오피스 COM (PowerShell) |

두 형식을 구분하지 않으면 많은 파일이 변환 실패합니다.  
Without distinguishing between these two formats, many files will fail to convert.

---

## 필요 환경 / Requirements

### HWP 5.0 변환 (Linux/WSL)
- Windows WSL (Ubuntu 권장)
- LibreOffice
- `libreoffice-h2orestart` (HWP 임포트 필터)
- `pyhwp` (암호 파일 감지용)

```bash
# 설치
sudo apt install libreoffice
sudo apt install libreoffice-h2orestart
pip install pyhwp --break-system-packages
```

### HWP 3.0 변환 (Windows PowerShell)
- Windows
- 한컴오피스 (2018 이상 권장, COM 자동화 지원)
- PowerShell

---

## 사용법 / Usage

### 1단계: HWP 5.0 → PDF (WSL에서 실행)

```bash
# 실행 권한 부여
chmod +x hwp5_to_pdf.sh

# 변환 실행 (백그라운드)
nohup bash hwp5_to_pdf.sh /mnt/f/your/folder > convert_log.txt 2>&1 &

# 진행 확인
LOG=convert_log.txt
echo "성공: $(grep '\[OK\]' $LOG | wc -l)"
echo "실패: $(grep '실패' $LOG | wc -l)"
echo "타임아웃: $(grep '타임아웃' $LOG | wc -l)"
```

### 2단계: HWP 3.0 → PDF (PowerShell에서 실행)

```powershell
# 실행 권한 설정 (최초 1회)
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned

# 변환 실행
& ".\hwp3_to_pdf.ps1" -SourcePath "F:\your\folder"

# 진행 확인
$log = ".\hwp3_convert_log.txt"
Write-Host "성공: $((Get-Content $log | Select-String '\[OK\]').Count)"
Write-Host "실패: $((Get-Content $log | Select-String '실패').Count)"
```

---

## 파일 구조 / File Structure

```
hwp-to-pdf-converter/
├── README.md              # 이 파일 / This file
├── hwp5_to_pdf.sh         # HWP 5.0 → PDF (WSL/bash)
└── hwp3_to_pdf.ps1        # HWP 3.0 → PDF (PowerShell)
```

---

## 작동 원리 / How It Works

### hwp5_to_pdf.sh
1. `find`로 모든 `.hwp` 파일 탐색 (공백·한글·특수문자 경로 안전 처리)
2. 파일 헤더 확인 → HWP 5.0(`d0cf11e0`)만 처리
3. `pyhwp`로 암호 파일 감지 → 별도 로그 저장
4. `LibreOffice --headless`로 PDF 변환
5. 60초 타임아웃, 3000개마다 프로세스 정리
6. 이미 변환된 파일 스킵 (중복 방지)

### hwp3_to_pdf.ps1
1. 파일 헤더 확인 → HWP 3.0(`48575020`)만 처리
2. 한컴오피스 COM 객체(`HWPFrame.HwpObject`) 생성
3. `Open()` → `SaveAs(PDF)` 순으로 변환
4. 이미 PDF 있으면 건너뜀(skip)

---

## 주의사항 / Notes

- `hwp3_to_pdf.ps1`은 **한컴오피스가 설치된 Windows**에서만 작동합니다.  
  `hwp3_to_pdf.ps1` only works on **Windows with Hancom Office installed**.
- 매우 오래된 HWP 파일(2.0 이하)은 한컴오피스도 변환하지 못할 수 있습니다.  
  Very old HWP files (v2.0 and below) may not convert even with Hancom Office.
- 변환 중 한컴오피스 창이 백그라운드에서 실행됩니다. 방해하지 마세요.  
  Hancom Office runs in the background during conversion. Do not interrupt it.

---

## 실제 변환 결과 / Real-world Results

약 7,000개 이상의 HWP 파일을 보유한 아카이브에서 테스트:

Tested on an archive with 7,000+ HWP files:

| 방법 / Method | 성공 / Success |
|--------------|---------------|
| LibreOffice (HWP 5.0) | 3,056개 |
| 한컴오피스 COM (HWP 3.0) | 777개 |
| **합계 / Total** | **3,833개** |

---

## 라이선스 / License

MIT License - 자유롭게 사용, 수정, 배포하세요.  
MIT License - Free to use, modify, and distribute.
