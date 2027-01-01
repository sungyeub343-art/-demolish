# =========================================================
# 네이버·빙 등 검색엔진에 "새 페이지/바뀐 페이지가 있다"고 바로 알리는 스크립트 (IndexNow)
#
# 사용법 (사이트에 배포가 끝난 뒤 실행):
#   powershell -ExecutionPolicy Bypass -File tools\indexnow.ps1            # 사이트맵 전체 전송
#   powershell -ExecutionPolicy Bypass -File tools\indexnow.ps1 -Only 시공사례   # 주소에 '시공사례'가 들어간 것만
#
# 키 파일: 사이트 맨 위 폴더의 09a122bb2847fbb68624d4de2da11e3a.txt (지우지 마세요)
# =========================================================
param([string]$Only = '')
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Key = '09a122bb2847fbb68624d4de2da11e3a'
# 네이버용 사이트맵이 전체 주소(구글용 + 지역 페이지)를 담고 있어 이쪽을 씁니다
$xml = [xml](Get-Content (Join-Path $Root 'sitemap-naver.xml') -Encoding UTF8 -Raw)
$urls = @($xml.urlset.url | ForEach-Object { $_.loc })
if ($Only) { $enc = [Uri]::EscapeDataString($Only); $urls = @($urls | Where-Object { $_ -like "*$enc*" }) }
# 한 번에 너무 많이 보내면 네이버가 거절(403)하므로 100개씩 나눠 보냅니다
for ($i = 0; $i -lt $urls.Count; $i += 100) {
  $chunk = @($urls[$i..([Math]::Min($i + 99, $urls.Count - 1))])
  $body = @{ host = 'demolish.co.kr'; key = $Key; keyLocation = "https://demolish.co.kr/$Key.txt"; urlList = $chunk } | ConvertTo-Json -Depth 3
  foreach ($ep in 'https://searchadvisor.naver.com/indexnow', 'https://api.indexnow.org/indexnow') {
    try {
      $r = Invoke-WebRequest -Uri $ep -Method Post -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -UseBasicParsing
      Write-Host "$ep -> $($r.StatusCode) ($($chunk.Count)개 주소)"
    } catch { Write-Host "$ep -> 실패: $($_.Exception.Message)" }
  }
}