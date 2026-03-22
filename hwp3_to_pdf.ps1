# HWP 3.0 → PDF 변환 스크립트
# 필요 환경: Windows + 한컴오피스 (HWP COM 자동화)
# 사용법: PowerShell에서 실행
#   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
#   & ".\hwp3_to_pdf.ps1" -SourcePath "D:\your\folder"

param(
    [string]$SourcePath = ".",
    [string]$LogFile = ".\hwp3_convert_log.txt"
)

Add-Content $LogFile "=== HWP 3.0 변환 시작: $(Get-Date) ==="
Write-Host "대상 폴더: $SourcePath"

# 한컴오피스 COM 객체 생성
try {
    $hwp = New-Object -ComObject HWPFrame.HwpObject
    $hwp.RegisterModule("FilePathCheckDLL", "FilePathCheckerModule")
} catch {
    Write-Host "[오류] 한컴오피스가 설치되어 있지 않거나 COM 등록이 안 되어 있습니다."
    exit 1
}

$files = Get-ChildItem -Path $SourcePath -Recurse -Include "*.hwp","*.HWP"
$ok = 0
$fail = 0

foreach ($file in $files) {
    $pdfPath = [System.IO.Path]::ChangeExtension($file.FullName, ".pdf")

    # 이미 PDF 있으면 스킵
    if (Test-Path $pdfPath) { continue }

    # HWP 3.0 헤더 확인 (48575020 = "HWP " 텍스트)
    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
    $header = "{0:X2}{1:X2}{2:X2}{3:X2}" -f $bytes[0],$bytes[1],$bytes[2],$bytes[3]
    if ($header -ne "48575020") { continue }

    Write-Host "변환중: $($file.Name)"

    try {
        $hwp.Open($file.FullName, "HWP", "forceopen:true")
        $hwp.SaveAs($pdfPath, "PDF", "")
        Write-Host "[OK] $($file.Name)"
        Add-Content $LogFile "[OK] $($file.FullName)"
        $ok++
    } catch {
        Write-Host "[실패] $($file.Name)"
        Add-Content $LogFile "[실패] $($file.FullName)"
        $fail++
    }
}

$hwp.Quit()
Write-Host "=== 완료: 성공 $ok / 실패 $fail ==="
Add-Content $LogFile "=== 완료: 성공 $ok / 실패 $fail / $(Get-Date) ==="
