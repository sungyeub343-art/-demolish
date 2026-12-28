# =========================================================
# 바른철거 - 사이트 점검 (build-pages.ps1 실행 뒤에 돌립니다)
#   powershell -ExecutionPolicy Bypass -File tools\check-site.ps1
# 사이트맵에 있는 페이지의 깨진 링크, 구조화 데이터 오류, 설명문 오류,
# 중복 제목·설명, 검색 제외 표시가 섞였는지 확인합니다.
# =========================================================
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$utf8 = New-Object Text.UTF8Encoding $false
$xml = [xml][IO.File]::ReadAllText("$Root\sitemap.xml", $utf8)
$locs = @($xml.urlset.url | ForEach-Object { [Uri]::UnescapeDataString($_.loc.Replace('https://demolish.co.kr','')) })
$badLd = @(); $badAttr = @(); $missing = @(); $noidx = @(); $broken = @{}; $titles = @{}; $descs = @{}; $h1 = @()
foreach ($u in $locs) {
  $f = Join-Path $Root (($u.Trim('/') -replace '/', '\') + '\index.html')
  if (-not (Test-Path -LiteralPath $f)) { $missing += $u; continue }
  $h = [IO.File]::ReadAllText($f, $utf8)
  foreach ($m in [regex]::Matches($h, '(?s)<script type="application/ld\+json">(.*?)</script>')) {
    try { $null = $m.Groups[1].Value | ConvertFrom-Json } catch { $badLd += $u }
  }
  foreach ($m in [regex]::Matches($h, '<meta [^\n]*content="([^\n]*)"\s*/?>')) { if ($m.Groups[1].Value.Contains('"')) { $badAttr += $u } }
  if ($h -match 'noindex') { $noidx += $u }
  if ([regex]::Matches($h, '<h1').Count -ne 1) { $h1 += $u }
  $t = [regex]::Match($h, '<title>(.*?)</title>').Groups[1].Value; $titles[$t] = 1 + $titles[$t]
  $d = [regex]::Match($h, 'name="description" content="(.*?)"').Groups[1].Value; $descs[$d] = 1 + $descs[$d]
  foreach ($m in [regex]::Matches($h, '(?:href|src)="(/[^"#?]*)"')) {
    $l = [Uri]::UnescapeDataString($m.Groups[1].Value)
    if ($broken.ContainsKey($l)) { continue }
    $p = Join-Path $Root ($l.Trim('/') -replace '/', '\'); if ($l.EndsWith('/')) { $p = Join-Path $p 'index.html' }
    $broken[$l] = -not (Test-Path -LiteralPath $p)
  }
}
"페이지 $($locs.Count)개 / 파일 없음 $($missing.Count) / 검색 제외 표시가 섞임 $($noidx.Count) $($noidx -join ', ')"
"구조화 데이터 오류 $(@($badLd | Select-Object -Unique).Count) $(@($badLd | Select-Object -Unique -First 3) -join ', ')"
"설명문 따옴표 오류 $(@($badAttr | Select-Object -Unique).Count) $(@($badAttr | Select-Object -Unique -First 3) -join ', ')"
"깨진 내부 링크: $(@($broken.Keys | Where-Object { $broken[$_] }) -join ', ')"
"H1 개수 이상: $($h1 -join ', ')"
"중복 제목: $(@($titles.Keys | Where-Object { $titles[$_] -gt 1 }) -join ' / ')"
"중복 설명: $(@($descs.Keys | Where-Object { $descs[$_] -gt 1 }) -join ' / ')"
