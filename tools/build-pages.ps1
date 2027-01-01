# =========================================================
# 바른철거 - 서비스 / 지역 페이지 자동 생성 스크립트
#
# 실행 방법 (프로젝트 폴더에서):
#   powershell -ExecutionPolicy Bypass -File tools\build-pages.ps1
#
# - 서비스/ 폴더와 지역/ 폴더를 지우고 새로 만듭니다.
# - sitemap.xml 도 새로 만듭니다.
# - 문구를 바꾸려면 이 파일의 내용을 고친 뒤 다시 실행하세요.
# - 시공사례는 tools\cases.ps1 에 적은 내용으로 만들어집니다.
# =========================================================
# -CasesFile, -Out : 미리보기용 (다른 사례 파일로 다른 폴더에 만들어 봄)
param([string]$CasesFile = '', [string]$Out = '')
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
if (-not $Out) { $Out = $Root }
if (-not $CasesFile) { $CasesFile = Join-Path $PSScriptRoot 'cases.ps1' }
$Site = 'https://demolish.co.kr'
$Tel = '010-3946-3614'
$Today = (Get-Date).ToString('yyyy-MM-dd')
$ServicesPosted = '2026-11-12'   # 서비스 안내 페이지를 처음 올린 날 (RSS 용)
$Utf8 = New-Object System.Text.UTF8Encoding $false

# ---------------------------------------------------------
# 지역 데이터 (짧은이름 | 정식이름 | 시·군·구 목록)
# 2026년 기준. 인천은 2026.7.1 행정체제 개편(제물포구·영종구·검단구) 반영.
# ---------------------------------------------------------
$RegionData = @'
서울|서울특별시|종로구 중구 용산구 성동구 광진구 동대문구 중랑구 성북구 강북구 도봉구 노원구 은평구 서대문구 마포구 양천구 강서구 구로구 금천구 영등포구 동작구 관악구 서초구 강남구 송파구 강동구
부산|부산광역시|중구 서구 동구 영도구 부산진구 동래구 남구 북구 해운대구 사하구 금정구 강서구 연제구 수영구 사상구 기장군
대구|대구광역시|중구 동구 서구 남구 북구 수성구 달서구 달성군 군위군
인천|인천광역시|제물포구 영종구 미추홀구 연수구 남동구 부평구 계양구 서구 검단구 강화군 옹진군
광주|광주광역시|동구 서구 남구 북구 광산구
대전|대전광역시|동구 중구 서구 유성구 대덕구
울산|울산광역시|중구 남구 동구 북구 울주군
세종|세종특별자치시|세종시
경기|경기도|수원시 성남시 의정부시 안양시 부천시 광명시 평택시 동두천시 안산시 고양시 과천시 구리시 남양주시 오산시 시흥시 군포시 의왕시 하남시 용인시 파주시 이천시 안성시 김포시 화성시 광주시 양주시 포천시 여주시 연천군 가평군 양평군
강원|강원특별자치도|춘천시 원주시 강릉시 동해시 태백시 속초시 삼척시 홍천군 횡성군 영월군 평창군 정선군 철원군 화천군 양구군 인제군 고성군 양양군
충북|충청북도|청주시 충주시 제천시 보은군 옥천군 영동군 증평군 진천군 괴산군 음성군 단양군
충남|충청남도|천안시 공주시 보령시 아산시 서산시 논산시 계룡시 당진시 금산군 부여군 서천군 청양군 홍성군 예산군 태안군
전북|전북특별자치도|전주시 군산시 익산시 정읍시 남원시 김제시 완주군 진안군 무주군 장수군 임실군 순창군 고창군 부안군
전남|전라남도|목포시 여수시 순천시 나주시 광양시 담양군 곡성군 구례군 고흥군 보성군 화순군 장흥군 강진군 해남군 영암군 무안군 함평군 영광군 장성군 완도군 진도군 신안군
경북|경상북도|포항시 경주시 김천시 안동시 구미시 영주시 영천시 상주시 문경시 경산시 의성군 청송군 영양군 영덕군 청도군 고령군 성주군 칠곡군 예천군 봉화군 울진군 울릉군
경남|경상남도|창원시 진주시 통영시 사천시 김해시 밀양시 거제시 양산시 의령군 함안군 창녕군 고성군 남해군 하동군 산청군 함양군 거창군 합천군
제주|제주특별자치도|제주시 서귀포시
'@

$Sidos = @()
foreach ($line in ($RegionData -split "`r?`n")) {
  if (-not $line.Trim()) { continue }
  $p = $line.Split('|')
  $Sidos += [pscustomobject]@{ Short = $p[0]; Full = $p[1]; Areas = @($p[2].Split(' ') | Where-Object { $_ }) }
}

# ---------------------------------------------------------
# 서비스 데이터
# ---------------------------------------------------------
$Services = @(
  [pscustomobject]@{
    Slug = '상가-원상복구'; Name = '상가 원상복구'; Icon = '🏪'
    Short = '임대 계약 종료 시 계약서 기준에 맞춰 원래 상태로 복구합니다. 건물주 확인까지 책임집니다.'
    Lead = '임대 계약이 끝나 점포를 비워야 할 때, 계약서에서 정한 상태로 되돌리는 작업입니다. 철거부터 폐기물 반출, 건물주 확인까지 바른철거가 한 번에 진행합니다.'
    Cases = @('임대 계약 만료로 점포를 비울 때', '업종 변경으로 기존 인테리어를 걷어낼 때', '건물주가 요구한 복구 범위를 맞춰야 할 때', '폐점 일정이 촉박해 빠르게 정리해야 할 때', '프랜차이즈 매장을 폐점할 때', '사무실·학원·병원을 이전할 때')
    Scope = @('가벽·칸막이·천장재 철거', '바닥재(타일·데코타일·에폭시) 제거', '주방 설비·덕트·간판 철거', '추가 설치한 조명·배선 철거(전원 차단 후)', '폐기물 분리·반출', '현장 청소 후 건물주 확인')
    Factors = @('면적과 층수, 엘리베이터 유무', '천장·바닥 마감재 종류', '주방·덕트 등 설비의 양', '폐기물 양과 종류', '작업 가능 시간(야간·주말 여부)')
    Faq = @(
      @('원상복구 범위는 어떻게 정하나요?', '임대차 계약서와 입점 당시 상태(사진)가 기준이 됩니다. 건물주나 관리실과 복구 범위를 먼저 확인해 주시면 그 범위에 맞춰 견적을 드립니다.'),
      @('건물주 확인까지 해주나요?', '작업이 끝나면 건물주·관리실과 함께 확인하고, 보완이 필요한 부분이 있으면 바로 처리합니다.'),
      @('영업 중인 건물에서도 작업할 수 있나요?', '주변 매장의 영업시간을 피해 야간이나 이른 시간에 작업하도록 일정을 조율합니다.')
    )
  },
  [pscustomobject]@{
    Slug = '아파트-주택-철거'; Name = '아파트 · 주택 철거'; Icon = '🏠'
    Short = '리모델링 전 내부 철거. 소음·분진 관리와 엘리베이터 보양으로 이웃 민원을 최소화합니다.'
    Lead = '리모델링을 시작하기 전, 기존 마감재와 설비를 걷어내는 작업입니다. 관리사무소 절차부터 보양, 소음·분진 관리, 폐기물 반출까지 이웃 피해가 없도록 진행합니다.'
    Cases = @('전체 리모델링(올수리) 전', '욕실·주방만 부분 교체할 때', '오래된 단독주택 내부를 정리할 때', '이사 전 짧은 기간에 공사해야 할 때', '누수·곰팡이로 마감재를 교체할 때', '세입자 교체 전 내부를 정리할 때')
    Scope = @('욕실 타일·도기·욕조 철거', '주방 싱크대·상부장 철거', '바닥재·걸레받이 제거', '몰딩·문틀·붙박이장 철거', '엘리베이터·복도 보양', '폐기물 반출과 청소')
    Factors = @('면적과 철거 범위(전체·부분)', '욕실 개수', '엘리베이터 사용 가능 여부와 시간', '폐기물 양', '관리사무소 작업 규정')
    Faq = @(
      @('관리사무소 신고도 해야 하나요?', '대부분의 아파트는 공사 전에 관리사무소 신고와 이웃 동의서가 필요합니다. 필요한 절차를 미리 안내해 드립니다.'),
      @('작업 시간은 어떻게 되나요?', '아파트 관리 규약에서 정한 공사 가능 시간 안에서 진행합니다. 보통 평일 낮 시간입니다.'),
      @('벽을 허물어 공간을 넓힐 수 있나요?', '건물을 지탱하는 내력벽은 철거할 수 없습니다. 비내력벽인지 먼저 확인한 뒤 작업 가능 여부를 안내해 드립니다.')
    )
  },
  [pscustomobject]@{
    Slug = '인테리어-내부철거'; Name = '인테리어 내부철거'; Icon = '🔨'
    Short = '사무실, 식당, 카페, 학원 등 각종 매장의 인테리어 철거를 빠르고 깔끔하게 진행합니다.'
    Lead = '사무실, 식당, 카페, 학원, 병원 등 매장의 기존 인테리어를 걷어내는 작업입니다. 다음 인테리어 공사가 바로 시작될 수 있도록 깔끔하게 정리해 드립니다.'
    Cases = @('사무실 이전·재배치', '식당·카페 업종 변경', '학원·병원 리뉴얼', '신규 입점 전 기존 인테리어 정리', '매장 일부만 부분 리모델링', '전시장·쇼룸 교체')
    Scope = @('경량 칸막이·가벽 철거', '텍스·석고보드 천장 철거', '바닥재 제거', '붙박이 가구·카운터 철거', '간판·사인물 철거', '폐기물 반출과 바닥 정리')
    Factors = @('면적', '마감재 종류', '철거할 구조물의 양', '작업 시간 제약', '반출 동선(층수·엘리베이터)')
    Faq = @(
      @('철거 후 바로 인테리어 공사를 시작할 수 있나요?', '다음 공사 일정에 맞춰 철거를 끝내고, 바로 시공할 수 있도록 바닥과 벽면을 정리해 드립니다.'),
      @('일부만 철거할 수도 있나요?', '네. 카운터만, 천장만처럼 필요한 부분만 철거할 수 있습니다.'),
      @('남은 집기도 처리해 주나요?', '폐기할 집기는 철거 폐기물과 함께 처리할 수 있습니다. 품목과 양을 알려주시면 견적에 포함해 드립니다.')
    )
  },
  [pscustomobject]@{
    Slug = '건물-해체'; Name = '건물 해체 · 철거'; Icon = '🏗️'
    Short = '단층 건물부터 다층 건물까지. 해체 계획서 작성과 인허가 절차를 함께 지원합니다.'
    Lead = '노후 주택, 상가 건물, 공장·창고 등 건물 전체를 해체하는 작업입니다. 해체 허가·신고 서류 준비부터 안전시설 설치, 장비 해체, 폐기물 반출까지 진행합니다.'
    Cases = @('노후 주택을 헐고 새로 지을 때', '상가 건물 재건축', '공장·창고 정리', '축사·부속 건물 철거', '화재·재해로 손상된 건물', '토지 매매 전 건물 정리')
    Scope = @('해체 허가·신고 서류 준비 지원', '석면 조사 여부 확인', '가설 울타리·분진망 설치', '중장비 해체 작업', '폐기물 분리·반출', '멸실 신고 안내')
    Factors = @('건물 구조(목조·조적·철근콘크리트·철골)', '연면적과 층수', '진입로와 장비 접근성', '석면 함유 여부', '폐기물 양')
    Faq = @(
      @('건물을 철거하려면 허가가 필요한가요?', '건축물관리법에 따라 관할 시·군·구청에 해체 허가 또는 해체 신고를 해야 합니다. 건물 규모에 따라 절차가 다르며, 필요한 서류 준비를 도와드립니다.'),
      @('석면이 있으면 어떻게 하나요?', '일정 규모 이상 건물은 해체 전에 석면 조사가 필요합니다. 석면이 확인되면 고용노동부에 등록된 석면 해체·제거 업체가 먼저 처리한 뒤 해체를 진행합니다.'),
      @('철거 후 따로 해야 할 일이 있나요?', '건물 해체가 끝나면 건축물대장 정리를 위해 멸실 신고를 해야 합니다. 절차를 안내해 드립니다.')
    )
  },
  [pscustomobject]@{
    Slug = '콘크리트-부분철거'; Name = '콘크리트 부분철거'; Icon = '🧱'
    Short = '문·창문 신설, 계단·엘리베이터 설치를 위한 옹벽·슬라브 커팅 작업을 정밀하게 시공합니다.'
    Lead = '건물 전체가 아니라 필요한 부분만 콘크리트를 절단하거나 깨는 작업입니다. 문·창문 신설, 계단·엘리베이터 개구부, 배관 관통 구멍 등을 정밀하게 시공합니다.'
    Cases = @('벽에 문·창문을 새로 낼 때', '계단·엘리베이터 개구부를 만들 때', '배관·덕트 관통 구멍(코어)이 필요할 때', '상가 출입구를 넓힐 때', '바닥 슬라브 일부를 철거할 때', '옹벽 일부를 정리할 때')
    Scope = @('습식 커팅(와이어쏘·월쏘)', '코어 드릴링', '브레이커 부분 파쇄', '절단면 정리', '잔재 반출', '작업 부위 보양')
    Factors = @('콘크리트 두께와 철근 배근', '절단 길이·면적', '작업 위치(층·실내외)', '용수·전원 사용 가능 여부', '구조 검토 필요 여부')
    Faq = @(
      @('아무 벽이나 뚫을 수 있나요?', '내력벽, 기둥, 보처럼 건물을 지탱하는 부분은 구조 검토가 먼저 필요합니다. 현장을 확인해 가능한 범위를 안내해 드립니다.'),
      @('먼지와 소음이 심한가요?', '물을 뿌리면서 자르는 습식 커팅으로 분진을 줄입니다. 소음이 나는 작업은 건물 규정에 맞는 시간에 진행합니다.'),
      @('작업 시간은 얼마나 걸리나요?', '절단 길이와 두께에 따라 다르며, 문 하나 크기의 개구부는 보통 하루 안에 끝납니다.')
    )
  },
  [pscustomobject]@{
    Slug = '폐기물-처리'; Name = '폐기물 처리'; Icon = '🚛'
    Short = '철거 후 발생하는 폐기물을 분리·수거하여 법적 기준에 맞게 적법하게 처리합니다.'
    Lead = '철거나 인테리어 공사 뒤에 남은 폐기물을 분리해 반출하고 적법하게 처리합니다. 처리 확인서를 발급해 드려 불법 투기 걱정이 없습니다.'
    Cases = @('철거 후 남은 폐기물', '인테리어 공사 잔재', '폐업·이전으로 남은 집기', '창고·공장 정리', '리모델링 혼합 폐기물', '소량 폐기물')
    Scope = @('콘크리트·목재·금속·혼합 폐기물 분리', '마대·톤백 포장', '차량 반출', '처리 확인서 발급', '현장 청소', '재활용 가능 자재 분리')
    Factors = @('폐기물 양(차량 대수)', '폐기물 종류', '반출 거리와 층수', '분리 상태', '차량 진입 가능 여부')
    Faq = @(
      @('처리 확인서를 받을 수 있나요?', '네. 적법하게 처리했다는 확인서를 발급해 드립니다.'),
      @('양이 적어도 가능한가요?', '소량도 가능합니다. 사진을 보내주시면 차량 크기와 비용을 안내해 드립니다.'),
      @('비용을 줄이는 방법이 있나요?', '폐기물이 종류별로 잘 나뉘어 있을수록 처리 비용이 줄어듭니다. 현장에서 분리 방법을 안내해 드립니다.')
    )
  }
)

# ---------------------------------------------------------
# 공통 함수
# ---------------------------------------------------------
function Enc([string]$path) {
  ($path.Split('/') | ForEach-Object { if ($_) { [Uri]::EscapeDataString($_) } else { '' } }) -join '/'
}
function ServiceUrl($s) { "/서비스/$($s.Slug)/" }
function SidoUrl($sd) { "/지역/$($sd.Short)/" }
function AreaUrl($sd, [string]$a) { "/지역/$($sd.Short)/$a/" }
function AreaLabel($sd, [string]$a) { if ($sd.Short -eq '세종') { '세종시' } else { "$($sd.Short) $a" } }

$Sitemap = New-Object System.Collections.Generic.List[string]
$PageHash = @{}
function Get-PageHash([string]$html) {
  # 제목·설명·본문만 비교 (헤더·푸터, '다른 글' 목록이 바뀐 것은 수정으로 치지 않음)
  $part = [regex]::Match($html, '<title>.*?</title>').Value + [regex]::Match($html, '<meta name="description"[^\n]*').Value
  $part += [regex]::Match($html, '(?s)<main.*?(?=<!--more-->|</main>)').Value
  $sha = [Security.Cryptography.SHA1]::Create()
  -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes(($part -replace "`r", ''))) | ForEach-Object { $_.ToString('x2') })
}

$SitemapNaver = New-Object System.Collections.Generic.List[string]
function Write-Page([string]$path, [string]$html, [bool]$noMap = $false, [bool]$naverOnly = $false) {
  $file = Join-Path $Out (($path.Trim('/') -replace '/', '\') + '\index.html')
  New-Item -ItemType Directory -Force (Split-Path -Parent $file) | Out-Null
  [IO.File]::WriteAllText($file, $html, $Utf8)
  if ($naverOnly) { $SitemapNaver.Add($path); $PageHash[$path] = Get-PageHash $html } elseif (-not $noMap) { $Sitemap.Add($path); $PageHash[$path] = Get-PageHash $html }
}

function Faq-Html($items) {
  ($items | ForEach-Object { @"
          <details class="faq__item">
            <summary>$($_[0])</summary>
            <p>$($_[1])</p>
          </details>
"@ }) -join "`n"
}

$ProcessHtml = @"
    <section class="section section--gray" id="process">
      <div class="container">
        <div class="section__head">
          <p class="section__eyebrow">PROCESS</p>
          <h2 class="section__title">진행 과정</h2>
          <p class="section__desc">문의부터 마무리까지 투명하게 진행합니다.</p>
        </div>
        <ol class="process">
          <li class="process__step"><span class="process__no">1</span><h3>상담 문의</h3><p>전화 또는 문자로 현장 위치와 평수를 알려주세요.</p></li>
          <li class="process__step"><span class="process__no">2</span><h3>현장 방문 견적</h3><p>직접 방문해 작업 범위를 확인하고 정확한 견적을 드립니다.</p></li>
          <li class="process__step"><span class="process__no">3</span><h3>계약 · 일정 조율</h3><p>작업 범위, 금액, 일정을 계약서로 명확히 정리합니다.</p></li>
          <li class="process__step"><span class="process__no">4</span><h3>철거 시공</h3><p>보양 작업 후 안전 수칙에 따라 철거를 진행합니다.</p></li>
          <li class="process__step"><span class="process__no">5</span><h3>폐기물 처리 · 청소</h3><p>폐기물 반출과 현장 정리 후 고객 확인으로 마무리합니다.</p></li>
        </ol>
      </div>
    </section>
"@

function Contact-Html([string]$where) {
  $title = if ($where) { "$where 무료 견적 상담" } else { '무료 견적 상담' }
  @"
    <section class="section section--accent" id="contact">
      <div class="container contact">
        <p class="section__eyebrow">CONTACT</p>
        <h2 class="section__title">$title</h2>
        <p class="contact__desc">현장 위치와 평수만 알려주셔도 빠르게 안내해 드립니다.</p>
        <a href="tel:$Tel" class="contact__tel">$Tel</a>
        <div class="contact__actions">
          <a href="tel:$Tel" class="btn btn--primary">📞 전화 상담</a>
          <a href="sms:$Tel" class="btn btn--ghost">💬 문자 문의</a>
        </div>
        <ul class="contact__list">
          <li><b>영업시간</b> 연중무휴</li>
          <li><b>서비스 지역</b> 전국</li>
        </ul>
      </div>
    </section>
"@
}

function Attr([string]$s) { $s -replace '"', '&quot;' }
function Json([string]$s) { $s -replace '\\', '\\' -replace '"', '\"' }

function Layout($o) {
  $canon = $Site + (Enc $o.Path)
  $crumbs = @(, @('홈', '/')) + $o.Crumbs
  $crumbHtml = (($crumbs | ForEach-Object { "<a href=""$($_[1])"">$($_[0])</a>" }) -join ' <span aria-hidden="true">›</span> ')
  $i = 0
  $ld = ($crumbs | ForEach-Object { $i++; "{""@type"":""ListItem"",""position"":$i,""name"":""$(Json $_[0])"",""item"":""$Site$(Enc $_[1])""}" }) -join ','
  @"
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>$(Attr $o.Title)</title>
  <meta name="description" content="$(Attr $o.Desc)">
$(if ($o.NoIndex) { '  <meta name="robots" content="noindex, follow">' } elseif ($o.GoogleNoIndex) { '  <meta name="googlebot" content="noindex, follow">' })
  <link rel="canonical" href="$canon">
  <link rel="alternate" type="application/rss+xml" title="바른철거 시공사례" href="$Site/rss.xml">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="바른철거">
  <meta property="og:locale" content="ko_KR">
  <meta property="og:title" content="$(Attr $o.Title)">
  <meta property="og:description" content="$(Attr $o.Desc)">
  <meta property="og:url" content="$canon">
  <meta property="og:image" content="$(if ($o.Image) { $Site + (Enc $o.Image) } else { "$Site/images/og-image.png" })">
  <link rel="icon" href="/favicon.ico" sizes="any">
  <link rel="icon" type="image/png" sizes="192x192" href="/icon-192.png">
  <link rel="apple-touch-icon" href="/apple-touch-icon.png">
  <meta name="theme-color" content="#16181d">
  <link rel="stylesheet" href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
  <link rel="stylesheet" href="/css/style.css">
  <script type="application/ld+json">{"@context":"https://schema.org","@type":"BreadcrumbList","itemListElement":[$ld]}</script>
$($o.ExtraHead)
</head>
<body>

  <header class="header" id="header">
    <div class="container header__inner">
      <a href="/" class="logo"><span class="logo__mark">바</span><span class="logo__text">바른철거</span></a>
      <nav class="nav" id="nav">
        <a href="/서비스/">서비스</a>
        <a href="/지역/">지역별</a>
        <a href="/시공사례/">시공사례</a>
        <a href="/철거가이드/">가이드</a>
        <a href="/뉴스/">뉴스</a>
        <a href="/#process">진행과정</a>
        <a href="/#faq">FAQ</a>
        <a href="#contact" class="nav__cta">무료견적</a>
      </nav>
      <a href="tel:$Tel" class="header__tel">📞 $Tel</a>
      <button class="menu-btn" id="menuBtn" aria-label="메뉴 열기"><span></span><span></span><span></span></button>
    </div>
  </header>

  <main id="top">
    <section class="page-hero">
      <div class="container">
        <nav class="breadcrumb" aria-label="현재 위치">$crumbHtml</nav>
        <h1>$($o.H1)</h1>
        <p class="page-hero__lead">$($o.Lead)</p>
        <div class="hero__actions">
          <a href="tel:$Tel" class="btn btn--primary">📞 전화 상담</a>
          <a href="sms:$Tel" class="btn btn--ghost">💬 문자 문의</a>
        </div>
      </div>
    </section>

$($o.Body)

$(Contact-Html $o.Where)
  </main>

  <footer class="footer">
    <div class="container">
      <div class="logo logo--footer"><span class="logo__mark">바</span><span class="logo__text">바른철거</span></div>
      <p>
        상호: 바른철거 | 대표: 남성엽<br>
        주소: 서울 동대문구 왕산로 25 | 전화: $Tel
      </p>
      $FooterLinks
      <p class="footer__copy">© <span id="year"></span> 바른철거. All rights reserved.</p>
    </div>
  </footer>

  <div class="quick-bar">
    <a href="tel:$Tel" class="quick-bar__call">📞 전화 상담</a>
    <a href="sms:$Tel" class="quick-bar__sms">💬 문자 문의</a>
  </div>

  <script src="/js/main.js"></script>
</body>
</html>
"@
}

function List-Html($items) { ($items | ForEach-Object { "<li>$_</li>" }) -join '' }

function ServiceCards-Html([string]$prefix, [string]$base) {
  $cards = $Services | ForEach-Object {
    $label = if ($prefix) { "$prefix $($_.Name)" } else { $_.Name }
    $href = if ($base) { "$base$($_.Slug)/" } else { ServiceUrl $_ }
    @"
          <a class="service" href="$href">
            <div class="service__icon">$($_.Icon)</div>
            <h3>$label</h3>
            <p>$($_.Short)</p>
            <span class="service__more">자세히 보기 →</span>
          </a>
"@
  }
  "        <div class=""services"">`n$($cards -join "`n")`n        </div>"
}

function SidoChips-Html($current) {
  $chips = $Sidos | ForEach-Object {
    $cls = if ($current -and $_.Short -eq $current) { 'chip is-current' } else { 'chip' }
    "<a class=""$cls"" href=""$(SidoUrl $_)"">$($_.Short)</a>"
  }
  "<div class=""chips"">$($chips -join '')</div>"
}

# ---------------------------------------------------------
# 시공사례 데이터 읽기 (tools\cases.ps1)
# ---------------------------------------------------------
$ServiceBySlug = @{}
foreach ($s in $Services) { $ServiceBySlug[$s.Slug] = $s }
$CaseSlugs = @{}
$caseIndex = 0
# Sido·Area·Date 는 비워둘 수 있습니다 (모르면 '' — 지어서 넣지 않습니다).
$Cases = @(@(& $CasesFile | Where-Object { $_ }) | ForEach-Object {
  $c = $_
  $caseIndex++
  if (-not $ServiceBySlug.ContainsKey($c.Service)) { throw "시공사례 '$($c.Title)': Service 값 '$($c.Service)'이(가) 서비스 목록에 없습니다." }
  $csd = $null
  if ($c.Sido) {
    $csd = $Sidos | Where-Object { $_.Short -eq $c.Sido } | Select-Object -First 1
    if (-not $csd) { throw "시공사례 '$($c.Title)': Sido 값 '$($c.Sido)'을(를) 찾을 수 없습니다." }
    if ($csd.Areas -notcontains $c.Area) { throw "시공사례 '$($c.Title)': '$($c.Sido)'에 Area '$($c.Area)'이(가) 없습니다." }
  }
  $slug = if ($c.Slug) { $c.Slug } else { (@($c.Date, $c.Sido, $c.Area, $c.Service) | Where-Object { $_ }) -join '-' }
  if ($CaseSlugs.ContainsKey($slug)) { $k = 2; while ($CaseSlugs.ContainsKey("$slug-$k")) { $k++ }; $slug = "$slug-$k" }
  $CaseSlugs[$slug] = 1
  $svc = $ServiceBySlug[$c.Service]
  [pscustomobject]@{
    Index = $caseIndex
    Date = "$($c.Date)"; Sido = "$($c.Sido)"; Area = "$($c.Area)"; SidoObj = $csd
    Svc = $svc; SvcName = ($svc.Name -replace ' · ', '·')
    Place = $c.Place; Size = $c.Size; Days = $c.Days
    Title = $c.Title; Summary = $c.Summary; Body = @($c.Body | Where-Object { $_ })
    Photos = @($c.Photos | Where-Object { $_ } | ForEach-Object { "/images/cases/$_" })
    Comment = $c.Comment; Posted = "$($c.Posted)"
    Url = "/시공사례/$slug/"; Label = $(if ($csd) { AreaLabel $csd $c.Area } else { '' })
    Meta = ((@(($c.Date -replace '-', '.'), $(if ($csd) { AreaLabel $csd $c.Area })) | Where-Object { $_ }) -join ' · ')
  }
} | Sort-Object @{ Expression = { $_.Date }; Descending = $true }, @{ Expression = { $_.Index } })

# 철거 뉴스 데이터 읽기 (tools\news.ps1)
$NewsFile = Join-Path $PSScriptRoot 'news.ps1'
$newsIndex = 0
$News = @()
if (Test-Path $NewsFile) {
  $News = @(@(& $NewsFile | Where-Object { $_ }) | ForEach-Object {
    $newsIndex++
    if (-not $_.Url -or -not $_.Source) { throw "뉴스 '$($_.Title)': Source 와 Url 은 꼭 적어야 합니다." }
    [pscustomobject]@{
      Index = $newsIndex; Date = "$($_.Date)"; Posted = "$($_.Posted)"
      Source = $_.Source; SrcUrl = $_.Url; Title = $_.Title; Summary = $_.Summary
      Points = @($_.Points | Where-Object { $_ }); Note = $_.Note
      Url = "/뉴스/$($_.Slug)/"
    }
  } | Sort-Object @{ Expression = { $_.Date }; Descending = $true }, @{ Expression = { $_.Index } })
}

# 철거 가이드 데이터 읽기 (tools\guides.ps1)
$GuidesFile = Join-Path $PSScriptRoot 'guides.ps1'
$Guides = @()
if (Test-Path $GuidesFile) {
  $Guides = @(@(& $GuidesFile | Where-Object { $_ }) | ForEach-Object {
    [pscustomobject]@{
      Posted = "$($_.Posted)"; Title = $_.Title; Summary = $_.Summary
      Sections = @($_.Sections); Refs = @($_.Refs | Where-Object { $_ })
      Url = "/철거가이드/$($_.Slug)/"
      Short = ($_.Title -replace '\s*[\(?].*$', '' -replace '\s*(,|—).*$', '')
    }
  })
}

# 모든 페이지 아래쪽(footer)에 들어가는 철거 가이드 링크
$FooterLinks = '<p class="footer__links">' + ((@($Services) | ForEach-Object { "<a href=""$(ServiceUrl $_)"">$($_.Name -replace ' · ', '·')</a>" }) -join ' · ') + ' · <a href="/지역/">지역별 철거</a> · <a href="/시공사례/">시공사례</a> · <a href="/철거가이드/">철거 가이드</a> · <a href="/뉴스/">철거 뉴스</a> · <a href="/회사소개/">회사 소개</a></p>'

# 가이드 글이 어떤 서비스와 관련 있는지 (서로 링크를 걸 때 씀. 첫 번째가 대표 서비스)
$GuideServices = @{
  '콘크리트-벽-개구부-커팅' = '콘크리트-부분철거'
  '위반건축물-불법증축-철거' = '건물-해체 아파트-주택-철거'
  '사무실-이전-원상복구' = '상가-원상복구 인테리어-내부철거'
  '욕실-철거-덧방-차이' ='아파트-주택-철거 인테리어-내부철거'
  '상가-간판-철거' = '상가-원상복구 인테리어-내부철거'
  '주택-철거-후-신축-순서' = '건물-해체 아파트-주택-철거'
  '철거-비용-결정-요소' ='상가-원상복구 아파트-주택-철거 인테리어-내부철거 건물-해체 콘크리트-부분철거 폐기물-처리'
  '상가-원상복구-범위' = '상가-원상복구 인테리어-내부철거'
  '폐업-점포철거비-지원' = '상가-원상복구 인테리어-내부철거'
  '식당-주방-철거-준비' = '상가-원상복구 인테리어-내부철거'
  '아파트-인테리어-철거-준비' = '아파트-주택-철거 인테리어-내부철거'
  '아파트-벽-철거-내력벽-확인' = '아파트-주택-철거 콘크리트-부분철거'
  '건물-해체-허가-신고-기준' = '건물-해체'
  '해체공사-감리-역할' = '건물-해체'
  '건축물-멸실신고-방법' = '건물-해체'
  '빈집-철거-지원사업-신청' = '건물-해체 아파트-주택-철거'
  '슬레이트-지붕-철거-지원사업' = '건물-해체'
  '철거-전-석면조사' = '건물-해체 인테리어-내부철거 아파트-주택-철거'
  '철거-이웃-건물-피해-예방' = '건물-해체 콘크리트-부분철거'
  '철거-공사-소음-먼지-기준' = '건물-해체 콘크리트-부분철거 아파트-주택-철거'
  '철거-공사-도로점용허가' = '건물-해체'
  '공장-창고-설비-철거-체크리스트' = '건물-해체 폐기물-처리'
  '화재-피해-건물-철거-정리' = '건물-해체 폐기물-처리'
  '철거-폐기물-5톤-기준-처리' = '폐기물-처리'
  '철거-폐기물-불법투기-주의' = '폐기물-처리'
  '대형폐기물-폐가전-버리는-방법' = '폐기물-처리'
  '철거-업체-선택-체크리스트' = '인테리어-내부철거 상가-원상복구 건물-해체 콘크리트-부분철거'
  '철거-공사-진행-순서' = '인테리어-내부철거 콘크리트-부분철거'
  '철거-전-전기-수도-가스-정리' = '인테리어-내부철거 건물-해체'
}
function Get-GuideSvcs($gd) {
  $k = $gd.Url.Trim('/').Split('/')[1]
  if ($GuideServices.ContainsKey($k)) { @($GuideServices[$k].Split(' ')) } else { @() }
}
# 대표 서비스인 글 먼저, 그다음 관련 글
function Get-GuidesFor([string]$slug) {
  $first = @($Guides | Where-Object { @(Get-GuideSvcs $_)[0] -eq $slug })
  $rest = @($Guides | Where-Object { @(Get-GuideSvcs $_) -contains $slug -and @(Get-GuideSvcs $_)[0] -ne $slug })
  @($first + $rest | Select-Object -First 5)
}
function GuideLinks-Html([string]$slug, [string]$heading) {
  $gs = @(Get-GuidesFor $slug)
  if (-not $gs.Count) { return '' }
  $lis = ($gs | ForEach-Object { "<li><a href=""$($_.Url)"">$($_.Title)</a></li>" }) -join ''
  "<div class=""case-area""><h2>$heading</h2><ul>$lis</ul></div>"
}

function CaseCard-Html($c) {
  $img = if ($c.Photos.Count) { "<img class=""case-card__img"" src=""$($c.Photos[0])"" alt=""$($c.Title)"" loading=""lazy"">" } else { '<div class="case-card__img case-card__img--empty">바른철거</div>' }
  @"
          <a class="case-card" href="$($c.Url)">
            $img
            <div class="case-card__body">
              <p class="case-card__meta"><span class="work__tag">$($c.SvcName)</span>$($c.Meta)</p>
              <h3>$($c.Title)</h3>
              <p>$($c.Summary)</p>
            </div>
          </a>
"@
}

function CaseGrid-Html($list) {
  "        <div class=""cases"">`n$((@($list) | ForEach-Object { CaseCard-Html $_ }) -join "`n")`n        </div>"
}

function CaseTabs-Html([string]$current) {
  $all = if (-not $current) { 'chip is-current' } else { 'chip' }
  $tabs = @("<a class=""$all"" href=""/시공사례/"">전체 <small>$($Cases.Count)</small></a>")
  foreach ($s in $Services) {
    $cnt = @($Cases | Where-Object { $_.Svc.Slug -eq $s.Slug }).Count
    $cls = if ($current -eq $s.Slug) { 'chip is-current' } else { 'chip' }
    $tabs += "<a class=""$cls"" href=""/시공사례/$($s.Slug)/"">$($s.Name -replace ' · ', '·') <small>$cnt</small></a>"
  }
  "<div class=""chips chips--tabs"">$($tabs -join '')</div>"
}

$CaseEmptyHtml = @"
        <div class="empty-state">
          <p class="empty-state__title">시공사례를 준비하고 있습니다</p>
          <p>실제 현장 사진과 작업 내용을 정리해 곧 올려 드리겠습니다.<br>지금 바로 상담이 필요하시면 전화나 문자로 문의해 주세요.</p>
          <a href="tel:$Tel" class="btn btn--primary">📞 $Tel</a>
        </div>
"@

# 지역·서비스 페이지 안에 넣는 "이 지역 시공사례" 블록
function AreaCases-Html($list, [string]$heading) {
  if (-not @($list).Count) { return '' }
  @"
    <section class="section section--gray">
      <div class="container">
        <div class="section__head">
          <p class="section__eyebrow">CASES</p>
          <h2 class="section__title">$heading</h2>
        </div>
$(CaseGrid-Html (@($list) | Select-Object -First 6))
      </div>
    </section>
"@
}

# ---------------------------------------------------------
# 기존 생성 폴더 정리
# ---------------------------------------------------------
foreach ($d in '서비스', '지역', '시공사례', '뉴스', '철거가이드') {
  $p = Join-Path $Out $d
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force }
}

# ---------------------------------------------------------
# 1) 서비스 목록 페이지  /서비스/
# ---------------------------------------------------------
$body = @"
    <section class="section" id="services">
      <div class="container">
        <div class="section__head">
          <p class="section__eyebrow">SERVICES</p>
          <h2 class="section__title">서비스 카테고리</h2>
          <p class="section__desc">필요한 작업을 선택하시면 작업 범위와 견적 기준을 자세히 보실 수 있습니다.</p>
        </div>
$(ServiceCards-Html '')
      </div>
    </section>
$ProcessHtml
"@
Write-Page '/서비스/' (Layout @{
  Path = '/서비스/'; Crumbs = @(, @('서비스', '/서비스/'))
  Title = '철거 서비스 | 상가 원상복구·아파트·인테리어·건물 해체 - 바른철거'
  Desc = '바른철거 철거 서비스 안내. 상가 원상복구, 아파트·주택 철거, 인테리어 내부철거, 건물 해체, 콘크리트 부분철거, 폐기물 처리. 전국 출장, 연중무휴 무료 견적.'
  H1 = '철거 <em>서비스</em>'; Lead = '현장 규모와 상관없이 모든 철거 작업이 가능합니다. 필요한 서비스를 선택해 주세요.'
  Body = $body; Where = ''
})

# ---------------------------------------------------------
# 2) 서비스 상세 페이지  /서비스/{서비스}/
# ---------------------------------------------------------
foreach ($s in $Services) {
  $others = ($Services | Where-Object { $_.Slug -ne $s.Slug } | ForEach-Object { "<a class=""chip"" href=""$(ServiceUrl $_)"">$($_.Name)</a>" }) -join ''
  $body = @"
    <section class="section">
      <div class="container prose">
        <div class="block">
          <h2>이럴 때 맡겨주세요</h2>
          <ul class="check-list">$(List-Html $s.Cases)</ul>
        </div>
        <div class="block">
          <h2>작업 범위</h2>
          <ul class="check-list">$(List-Html $s.Scope)</ul>
        </div>
        <div class="block">
          <h2>견적에 영향을 주는 요소</h2>
          <p>$($s.Name) 비용은 현장 조건에 따라 달라집니다. 아래 항목을 현장에서 확인한 뒤 정확한 견적을 드리며, 사진을 먼저 보내주시면 대략적인 금액을 안내해 드릴 수 있습니다.</p>
          <ul class="check-list">$(List-Html $s.Factors)</ul>
        </div>
      </div>
    </section>
$(AreaCases-Html @($Cases | Where-Object { $_.Svc.Slug -eq $s.Slug }) "$($s.Name) 시공사례")
$($ProcessHtml -replace 'section section--gray', 'section')
    <section class="section" id="faq">
      <div class="container container--narrow">
        <div class="section__head">
          <p class="section__eyebrow">FAQ</p>
          <h2 class="section__title">$($s.Name) 자주 묻는 질문</h2>
        </div>
        <div class="faq">
$(Faq-Html $s.Faq)
        </div>
        $(GuideLinks-Html $s.Slug "$($s.Name) 전에 읽어 보세요")
      </div>
    </section>
    <section class="section section--gray">
      <div class="container prose">
        <div class="block">
          <h2>지역별 $($s.Name)</h2>
          <p>바른철거는 전국으로 출장합니다. 지역을 선택하시면 지역별 안내를 보실 수 있습니다.</p>
          $(SidoChips-Html $null)
        </div>
        <div class="block">
          <h2>다른 서비스</h2>
          <div class="chips">$others</div>
        </div>
      </div>
    </section>
"@
  $sn = $s.Name -replace ' · ', '·'
  $svcLd = "  <script type=""application/ld+json"">{""@context"":""https://schema.org"",""@type"":""Service"",""name"":""$sn"",""serviceType"":""$sn"",""description"":""$(Json $s.Short)"",""url"":""$Site$(Enc (ServiceUrl $s))"",""areaServed"":{""@type"":""Country"",""name"":""대한민국""},""provider"":{""@type"":""HomeAndConstructionBusiness"",""@id"":""$Site/#business"",""name"":""바른철거"",""url"":""$Site/"",""telephone"":""+82-10-3946-3614""}}</script>"
  Write-Page (ServiceUrl $s) (Layout @{
    ExtraHead = $svcLd
    Path = (ServiceUrl $s); Crumbs = @(@('서비스', '/서비스/'), @($s.Name, (ServiceUrl $s)))
    Title = "$($s.Name -replace ' · ', '·') 업체 | 무료 현장 견적 - 바른철거"
    Desc = "바른철거 $($s.Name). $($s.Short) 전국 출장, 연중무휴 무료 현장 견적 $Tel."
    H1 = "$($s.Icon) $($s.Name)"; Lead = $s.Lead
    Body = $body; Where = ''
  })
}

# ---------------------------------------------------------
# 3) 지역 전체 페이지  /지역/
# ---------------------------------------------------------
$cards = $Sidos | ForEach-Object {
  $sd = $_
  $chips = ($sd.Areas | ForEach-Object { "<a class=""chip"" href=""$(AreaUrl $sd $_)"">$_</a>" }) -join ''
  @"
          <div class="sido-card">
            <h2><a href="$(SidoUrl $sd)">$($sd.Full)</a><span class="sido-card__count">$($sd.Areas.Count)곳</span></h2>
            <div class="chips">$chips</div>
          </div>
"@
}
$total = ($Sidos | ForEach-Object { $_.Areas.Count } | Measure-Object -Sum).Sum
$body = @"
    <section class="section section--gray">
      <div class="container">
        <div class="section__head">
          <p class="section__eyebrow">SERVICE AREA</p>
          <h2 class="section__title">지역을 선택하세요</h2>
          <p class="section__desc">전국 17개 시·도, $($total)개 시·군·구 어디든 출장합니다.</p>
        </div>
        <div class="sido-grid">
$($cards -join "`n")
        </div>
      </div>
    </section>
"@
Write-Page '/지역/' (Layout @{
  Path = '/지역/'; Crumbs = @(, @('지역별', '/지역/'))
  Title = '지역별 철거 | 전국 시·군·구 출장 - 바른철거'
  Desc = "바른철거 지역별 철거 안내. 서울·경기·인천부터 제주까지 전국 $($total)개 시·군·구 출장. 상가 원상복구, 인테리어 철거, 건물 해체. 연중무휴 무료 견적 $Tel."
  H1 = '전국 <em>지역별</em> 철거'; Lead = '바른철거는 서울 동대문구에 사무실을 두고 전국으로 출장합니다. 현장이 있는 지역을 선택해 주세요.'
  Body = $body; Where = ''
})

# ---------------------------------------------------------
# 4) 시·도 페이지  /지역/{시도}/
# ---------------------------------------------------------
foreach ($sd in $Sidos) {
  $chips = ($sd.Areas | ForEach-Object { "<a class=""chip"" href=""$(AreaUrl $sd $_)"">$(if ($sd.Short -eq '세종') { '세종시 전 지역' } else { $_ })</a>" }) -join ''
  $body = @"
    <section class="section">
      <div class="container prose">
        <div class="block">
          <h2>$($sd.Full) 시·군·구 선택</h2>
          <p>$($sd.Full) $($sd.Areas.Count)개 지역 모두 출장합니다. 지역을 선택하시면 지역별 안내를 보실 수 있습니다.</p>
          <div class="chips">$chips</div>
        </div>
      </div>
    </section>
    <section class="section section--gray" id="services">
      <div class="container">
        <div class="section__head">
          <p class="section__eyebrow">SERVICES</p>
          <h2 class="section__title">$($sd.Short) 철거 서비스</h2>
        </div>
$(ServiceCards-Html $sd.Short)
      </div>
    </section>
    <section class="section">
      <div class="container prose">
        <div class="block">
          <h2>다른 시·도</h2>
          $(SidoChips-Html $sd.Short)
        </div>
      </div>
    </section>
"@
  Write-Page (SidoUrl $sd) (Layout @{
    Path = (SidoUrl $sd); Crumbs = @(@('지역별', '/지역/'), @($sd.Short, (SidoUrl $sd)))
    Title = "$($sd.Short) 철거 | $($sd.Full) 상가 원상복구·인테리어·건물 해체 - 바른철거"
    Desc = "$($sd.Full) 철거 전문 바른철거. $($sd.Areas.Count)개 시·군·구 출장. 상가 원상복구, 아파트·주택 철거, 인테리어 내부철거, 건물 해체, 폐기물 처리. 연중무휴 무료 견적 $Tel."
    H1 = "$($sd.Full) <em>철거</em>"; Lead = "$($sd.Full) 전 지역 철거 현장으로 출장합니다. 현장 방문 견적부터 철거, 폐기물 반출까지 한 번에 진행합니다."
    Body = $body; Where = $sd.Short
  })
}

# ---------------------------------------------------------
# 5) 시·군·구 페이지  /지역/{시도}/{시군구}/
# ---------------------------------------------------------
$Jobs = @{
  '구' = @('상가 원상복구', '사무실·매장 인테리어 철거', '아파트 리모델링 철거', '콘크리트 부분철거')
  '시' = @('아파트·주택 철거', '상가 원상복구', '공장·창고 철거', '노후 건물 해체')
  '군' = @('단독주택·농가 철거', '창고·축사 철거', '노후 건물 해체', '폐기물 처리')
}
$TypeNote = @{
  '구' = '상가와 아파트 현장은 건물 관리 규정, 엘리베이터 사용 시간, 주변 영업장과 이웃을 함께 고려해야 합니다. 바른철거는 작업 전 관리실과 일정을 조율하고, 보양 작업과 분진·소음 관리로 민원을 줄입니다.'
  '시' = '아파트와 상가뿐 아니라 공장·창고, 노후 주택까지 현장 유형이 다양합니다. 바른철거는 현장 구조와 장비 진입 여부를 먼저 확인해 현장에 맞는 방식으로 철거합니다.'
  '군' = '단독주택, 창고, 축사 같은 현장은 장비 진입로와 작업 공간을 먼저 확인해야 합니다. 바른철거는 진입로와 작업 여건을 미리 살피고, 해체 신고와 폐기물 반출까지 함께 안내합니다.'
}

# 지역 × 서비스 페이지용: 서비스별·지역 유형별 안내 문구
$SvcTypeNote = @{
  '상가-원상복구' = @{
    '구' = '상가가 밀집한 지역은 관리실 작업 규정과 주변 매장 영업시간을 함께 맞춰야 합니다. 작업 시간과 반출 동선을 관리실과 먼저 협의한 뒤 진행합니다.'
    '시' = '시내 상가부터 외곽 대형 매장까지 규모가 다양합니다. 면적과 층수, 반출 동선을 현장에서 확인해 작업 인원과 차량을 맞춥니다.'
    '군' = '읍·면 소재지의 상가나 단독 매장은 차량을 가까이 세울 수 있는 경우가 많아 반출이 수월한 편입니다. 이동 거리를 고려해 방문 횟수를 줄이도록 일정을 짭니다.'
  }
  '아파트-주택-철거' = @{
    '구' = '아파트 단지가 많은 지역은 관리사무소 신고, 이웃 동의, 엘리베이터 보양이 필수입니다. 관리 규약에서 정한 작업 시간을 지켜 진행합니다.'
    '시' = '아파트, 단독주택, 빌라가 섞여 있어 현장마다 반출 방법이 다릅니다. 엘리베이터가 없는 빌라는 계단 반출 인원을 따로 계획합니다.'
    '군' = '단독주택과 농가 주택은 오래된 마감재가 여러 겹 덧대어진 경우가 많습니다. 현장을 확인해 철거 범위와 폐기물 양을 먼저 정리합니다.'
  }
  '인테리어-내부철거' = @{
    '구' = '사무실과 매장이 밀집한 지역은 건물 출입 시간과 하역 공간이 제한되는 경우가 많습니다. 건물 관리 규정에 맞춰 반출 시간을 정합니다.'
    '시' = '도심 상가와 사무실, 신도시 상가 입점 현장까지 고루 진행합니다. 다음 인테리어 공사 일정에 맞춰 철거를 마무리합니다.'
    '군' = '식당, 카페, 사무실 같은 단독 매장도 진행합니다. 철거할 품목을 미리 정리해 주시면 한 번의 방문으로 끝낼 수 있도록 준비합니다.'
  }
  '건물-해체' = @{
    '구' = '건물이 밀집한 지역은 인접 건물과 보행자 안전이 가장 중요합니다. 가설 울타리와 분진망을 설치하고, 해체 허가·신고 절차를 거쳐 진행합니다.'
    '시' = '노후 주택, 상가 건물, 공장·창고까지 구조와 규모가 다양합니다. 구조와 진입로를 확인해 장비 규모를 정하고, 해체 허가·신고 서류 준비를 돕습니다.'
    '군' = '단독주택, 창고, 축사 해체가 많습니다. 장비 진입로와 작업 공간을 먼저 확인하고, 해체 신고부터 멸실 신고까지 안내합니다.'
  }
  '콘크리트-부분철거' = @{
    '구' = '상가 출입구 확장, 계단·엘리베이터 개구부처럼 건물 안에서 하는 작업이 많습니다. 습식 커팅으로 분진을 줄이고 건물 규정 시간에 맞춰 작업합니다.'
    '시' = '상가·주택 개구부부터 공장 바닥 슬라브 절단까지 진행합니다. 용수와 전원 사용 여부를 미리 확인해 작업을 준비합니다.'
    '군' = '창고·주택의 문·창문 신설이나 옹벽 정리 같은 작업을 진행합니다. 현장에 용수나 전원이 없으면 필요한 장비를 따로 챙겨 갑니다.'
  }
  '폐기물-처리' = @{
    '구' = '골목이 좁거나 주정차가 어려운 곳은 차량 크기와 상차 시간을 미리 정해야 합니다. 현장 여건에 맞는 차량으로 반출합니다.'
    '시' = '소량 폐기물부터 공장·창고 정리까지 양이 다양합니다. 사진으로 양을 확인해 차량 크기와 대수를 안내해 드립니다.'
    '군' = '창고·축사 정리나 주택 정리 폐기물을 수거합니다. 이동 거리를 고려해 한 번에 반출할 수 있도록 차량을 맞춥니다.'
  }
}
$ComboCount = 0
$ComboIndexed = 0

$n = 0
foreach ($sd in $Sidos) {
  foreach ($a in $sd.Areas) {
    $n++
    $type = $a.Substring($a.Length - 1)
    if (-not $Jobs.ContainsKey($type)) { $type = '시' }
    $label = AreaLabel $sd $a
    $full = if ($sd.Short -eq '세종') { $sd.Full } else { "$($sd.Full) $a" }
    $office = if ($sd.Short -eq '세종') { '세종시청' } elseif ($type -eq '시') { "$($a)청 또는 관할 구청" } else { "$($a)청" }
    $j = $Jobs[$type]

    $lead = switch ($n % 3) {
      0 { "$($full)에서 철거가 필요하신가요? 바른철거는 $($j[0]), $($j[1])부터 $($j[2])까지 현장 방문 견적, 철거, 폐기물 반출을 한 번에 진행합니다." }
      1 { "$full 현장의 $($j[0]), $($j[1]), $($j[3]) 작업을 맡겨주세요. 직영 시공으로 견적 그대로 진행하고, 폐기물 처리 확인서까지 발급해 드립니다." }
      2 { "바른철거는 $full 현장까지 직접 찾아갑니다. $($j[0])부터 $($j[2])까지, 현장 조건을 직접 확인한 뒤 정확한 견적을 드립니다." }
    }
    $faq = @(
      @("$($label)도 출장 가능한가요?", "네. 바른철거는 서울 동대문구에 사무실을 두고 전국으로 출장합니다. $full 현장도 위치와 작업 범위를 알려주시면 방문 일정을 잡아 드립니다."),
      @("$label 철거 비용은 어떻게 정해지나요?", '철거 비용은 지역보다 현장 조건에 따라 달라집니다. 면적, 마감재 종류, 층수와 엘리베이터 유무, 폐기물 양, 작업 가능 시간을 현장에서 확인한 뒤 정확한 견적을 드립니다. 사진을 먼저 보내주시면 대략적인 금액을 안내해 드릴 수 있습니다.'),
      @("$($label)에서 건물 전체를 철거하려면 신고가 필요한가요?", "건물 전체를 해체할 때는 건축물관리법에 따라 관할 행정기관($office)에 해체 허가 또는 해체 신고를 해야 합니다. 건물 규모에 따라 절차가 다르며, 바른철거가 서류 준비를 도와드립니다. 내부 인테리어 철거는 보통 해당되지 않지만 건물 관리 규정은 미리 확인해야 합니다."),
      @('주말이나 야간에도 작업하나요?', '바른철거는 연중무휴로 상담합니다. 아파트는 관리 규약에서 정한 시간에, 상가는 영업시간을 피해 야간에 작업하는 등 현장 규정에 맞춰 일정을 조율합니다.')
    )

    $siblings = ($sd.Areas | Where-Object { $_ -ne $a } | ForEach-Object { "<a class=""chip"" href=""$(AreaUrl $sd $_)"">$_</a>" }) -join ''
    $siblingBlock = if ($siblings) { @"
        <div class="block">
          <h2>$($sd.Full) 다른 지역</h2>
          <div class="chips">$siblings</div>
        </div>
"@ } else { '' }

    # ----- 철거 키워드별 본문 (지역명 + 철거 키워드 조합) -----
    $aurl = AreaUrl $sd $a
    $kwFirm = if ($n % 2) { "$label 철거업체를 고르실 때는 견적서에 철거 범위, 폐기물 처리 비용, 추가 비용 조건이 빠짐없이 적혀 있는지 먼저 확인하세요. 바른철거는 현장을 직접 본 뒤 항목별로 나눈 견적서를 드리고, 직영 인력으로 시공해 견적 그대로 진행합니다." } else { "바른철거는 $full 철거 현장을 직접 방문해 작업 범위를 확인한 뒤 항목별 견적서를 드립니다. 하도급 없이 직영으로 시공하고, 작업 중 임의로 금액을 올리지 않습니다. 업체를 비교하실 때는 폐기물 처리 비용이 견적에 포함됐는지 꼭 확인하세요." }
    $kwShop = @{
      '구' = "상가와 사무실이 많은 지역이라 임대 계약이 끝날 때 하는 원상복구 문의가 많습니다."
      '시' = "시내 상가부터 외곽 대형 매장까지 원상복구 규모가 다양합니다."
      '군' = "읍·면 소재지의 식당, 카페, 단독 매장 원상복구도 진행합니다."
    }[$type]
    $kwBuild = @{
      '구' = "건물이 붙어 있는 도심은 인접 건물 보호와 보행자 안전 관리가 핵심입니다."
      '시' = "노후 주택, 상가 건물, 공장·창고까지 건물 철거 현장의 구조와 규모가 다양합니다."
      '군' = "단독주택, 농가 창고, 축사처럼 장비 진입로 확인이 먼저 필요한 건물 철거가 많습니다."
    }[$type]
    $kwBody = @"
        <div class="block kw-block">
          <h2>$label 철거 서비스별 안내</h2>
          <h3>$label 철거업체 선택</h3>
          <p>$kwFirm <a href="/철거가이드/철거-업체-선택-체크리스트/">철거업체 선택 체크리스트</a>도 참고해 보세요.</p>
          <h3>$label 상가 철거 · 원상복구</h3>
          <p>$kwShop 상가 철거는 천장, 칸막이, 바닥재, 간판, 주방 설비를 걷어내고 임대차 계약서에 적힌 원상복구 범위에 맞춰 마무리합니다. 복구 범위는 건물주와 미리 정해 두시면 분쟁을 줄일 수 있습니다. <a href="$($aurl)상가-원상복구/">$label 상가 원상복구 안내 →</a></p>
          <h3>$label 인테리어 철거 · 내부 철거</h3>
          <p>사무실, 매장, 식당, 학원의 기존 인테리어를 걷어내는 내부 철거입니다. 다음 인테리어 공사 일정에 맞춰 철거를 끝내고, 살릴 설비와 철거할 설비를 현장에서 함께 표시합니다. <a href="$($aurl)인테리어-내부철거/">$label 인테리어 철거 안내 →</a></p>
          <h3>$label 아파트 · 주택 철거</h3>
          <p>리모델링 전 욕실, 주방, 마루, 샷시, 벽체를 철거합니다. 아파트는 관리사무소 공사 신고와 엘리베이터 보양을 먼저 하고, 벽을 허물 때는 <a href="/철거가이드/아파트-벽-철거-내력벽-확인/">내력벽인지 확인</a>한 뒤 진행합니다. <a href="$($aurl)아파트-주택-철거/">$label 아파트·주택 철거 안내 →</a></p>
          <h3>$label 건물 철거 · 건물 해체</h3>
          <p>$kwBuild 건물 전체를 철거할 때는 관할 행정기관($office)에 해체 허가나 해체 신고를 하고, 철거가 끝나면 <a href="/철거가이드/건축물-멸실신고-방법/">건축물 멸실신고</a>를 합니다. <a href="$($aurl)건물-해체/">$label 건물 해체 안내 →</a></p>
          <h3>$label 콘크리트 철거 · 부분 철거</h3>
          <p>출입구 확장, 문·창문 신설, 계단 개구부처럼 건물의 일부만 잘라내는 작업입니다. 습식 커팅으로 분진을 줄이고, 구조 검토가 필요한 벽은 먼저 확인합니다. <a href="$($aurl)콘크리트-부분철거/">$label 콘크리트 부분철거 안내 →</a></p>
          <h3>$label 철거 폐기물 처리</h3>
          <p>철거 후 나오는 폐기물은 종류별로 분리해 허가받은 처리업체로 반출하고, 처리 확인서를 발급해 드립니다. 폐기물을 무단으로 버리면 의뢰인도 책임을 질 수 있으니 <a href="/철거가이드/철거-폐기물-불법투기-주의/">불법투기 주의사항</a>을 확인해 보세요. <a href="$($aurl)폐기물-처리/">$label 폐기물 처리 안내 →</a></p>
          <h3>$label 철거 비용 · 견적</h3>
          <p>철거 비용은 지역보다 면적, 마감재 종류, 층수와 엘리베이터 유무, 폐기물 양, 작업 가능 시간에 따라 달라집니다. 현장 사진을 먼저 보내주시면 대략적인 금액을 안내해 드리고, 현장 방문 견적은 무료입니다.</p>
        </div>
"@

    $body = @"
    <section class="section">
      <div class="container prose">
        <div class="block">
          <h2>$label 철거, 이렇게 진행합니다</h2>
          <p>$($TypeNote[$type])</p>
          <p>현장 방문 견적은 무료이며, 견적을 드린 뒤에는 작업 중 임의로 금액을 올리지 않습니다. 철거 후 발생한 폐기물은 종류별로 분리해 적법하게 처리하고 처리 확인서를 발급해 드립니다.</p>
        </div>
        <div class="block">
          <h2>$($label)에서 맡기실 수 있는 작업</h2>
          <ul class="check-list">$(List-Html $j)</ul>
        </div>
$kwBody
      </div>
    </section>
    <section class="section section--gray" id="services">
      <div class="container">
        <div class="section__head">
          <p class="section__eyebrow">SERVICES</p>
          <h2 class="section__title">$label 철거 서비스</h2>
        </div>
$(ServiceCards-Html $label (AreaUrl $sd $a))
      </div>
    </section>
$(AreaCases-Html @($Cases | Where-Object { $_.Sido -eq $sd.Short -and $_.Area -eq $a }) "$label 시공사례")
$($ProcessHtml -replace 'section section--gray', 'section')
    <section class="section section--gray" id="faq">
      <div class="container container--narrow">
        <div class="section__head">
          <p class="section__eyebrow">FAQ</p>
          <h2 class="section__title">$label 철거 자주 묻는 질문</h2>
        </div>
        <div class="faq">
$(Faq-Html $faq)
        </div>
      </div>
    </section>
    <section class="section">
      <div class="container prose">
$siblingBlock
        <div class="block">
          <h2>다른 시·도</h2>
          $(SidoChips-Html $sd.Short)
        </div>
      </div>
    </section>
"@
    $crumbs = if ($sd.Short -eq '세종') { @(@('지역별', '/지역/'), @('세종', (SidoUrl $sd)), @('세종시', (AreaUrl $sd $a))) } else { @(@('지역별', '/지역/'), @($sd.Short, (SidoUrl $sd)), @($a, (AreaUrl $sd $a))) }

    # 구글은 지역 이름만 바꾼 비슷한 페이지가 많으면 사이트 전체 평가를 낮출 수 있어(도어웨이 페이지),
    # 구글에는 서울(사무실 지역) + 실제 시공사례가 있는 지역만 노출. 네이버에는 그대로 노출.
    $areaGoogle = ($sd.Short -eq '서울') -or (@($Cases | Where-Object { $_.Sido -eq $sd.Short -and $_.Area -eq $a }).Count -gt 0)
    Write-Page (AreaUrl $sd $a) (Layout @{
      GoogleNoIndex = (-not $areaGoogle)
      Path = (AreaUrl $sd $a); Crumbs = $crumbs
      Title = "$label 철거업체 | 상가 원상복구·인테리어 철거·건물 해체 - 바른철거"
      Desc = "$full 철거업체 바른철거. 상가 철거·원상복구, 인테리어 철거, 아파트 철거, 건물 해체, 폐기물 처리까지 무료 현장 견적. 연중무휴 $Tel."
      H1 = "$label <em>철거</em>"; Lead = $lead
      Body = $body; Where = $label
    }) $false (-not $areaGoogle)

    # ----- 5-1) 지역 × 서비스 페이지  /지역/{시도}/{시군구}/{서비스}/ -----
    $areaUrl = AreaUrl $sd $a
    $si = 0
    foreach ($svc in $Services) {
      $si++
      $sname = $svc.Name -replace ' · ', '·'
      $url = "$areaUrl$($svc.Slug)/"
      $clead = switch (($n + $si) % 3) {
        0 { "$full 현장의 $sname, 바른철거가 직접 시공합니다. $($svc.Short)" }
        1 { "$full $sname 문의는 바른철거로 연락주세요. 현장을 직접 확인한 뒤 정확한 견적을 드리고, 견적 그대로 진행합니다." }
        2 { "바른철거는 $full 현장까지 직접 찾아갑니다. $sname 작업 범위를 확인하고 폐기물 반출까지 한 번에 마무리합니다." }
      }
      $cfaq = @($svc.Faq) + , @("$label $($sname)도 출장 가능한가요?", "네. 바른철거는 서울 동대문구에 사무실을 두고 전국으로 출장합니다. $full 현장도 위치와 작업 범위를 알려주시면 방문 일정을 잡아 드립니다.")
      if ($svc.Slug -eq '건물-해체') {
        $cfaq += , @("$label 해체 허가·신고는 어디에 하나요?", "관할 행정기관($office)에 해체 허가 또는 해체 신고를 합니다. 건물 규모와 구조에 따라 허가 대상인지 신고 대상인지가 달라지며, 바른철거가 필요한 서류 준비를 도와드립니다.")
      }
      $otherSvc = ($Services | Where-Object { $_.Slug -ne $svc.Slug } | ForEach-Object { "<a class=""chip"" href=""$areaUrl$($_.Slug)/"">$($_.Name -replace ' · ', '·')</a>" }) -join ''
      $sibSvc = ($sd.Areas | Where-Object { $_ -ne $a } | ForEach-Object { "<a class=""chip"" href=""$(AreaUrl $sd $_)$($svc.Slug)/"">$_</a>" }) -join ''
      $sibSvcBlock = if ($sibSvc) { @"
        <div class="block">
          <h2>$($sd.Full) 다른 지역 $sname</h2>
          <div class="chips">$sibSvc</div>
        </div>
"@ } else { '' }

      $cbody = @"
    <section class="section">
      <div class="container prose">
        <div class="block">
          <h2>$label $sname 안내</h2>
          <p>$($svc.Lead)</p>
          <p>$($SvcTypeNote[$svc.Slug][$type])</p>
        </div>
        <div class="block">
          <h2>이럴 때 맡겨주세요</h2>
          <ul class="check-list">$(List-Html $svc.Cases)</ul>
        </div>
        <div class="block">
          <h2>작업 범위</h2>
          <ul class="check-list">$(List-Html $svc.Scope)</ul>
        </div>
        <div class="block">
          <h2>견적에 영향을 주는 요소</h2>
          <ul class="check-list">$(List-Html $svc.Factors)</ul>
          <p>현장 방문 견적은 무료입니다. 사진을 먼저 보내주시면 대략적인 금액을 안내해 드립니다.</p>
        </div>
      </div>
    </section>
$(AreaCases-Html @($Cases | Where-Object { $_.Sido -eq $sd.Short -and $_.Area -eq $a -and $_.Svc.Slug -eq $svc.Slug }) "$label $sname 시공사례")
$ProcessHtml
    <section class="section" id="faq">
      <div class="container container--narrow">
        <div class="section__head">
          <p class="section__eyebrow">FAQ</p>
          <h2 class="section__title">$label $sname 자주 묻는 질문</h2>
        </div>
        <div class="faq">
$(Faq-Html $cfaq)
        </div>
      </div>
    </section>
    <section class="section section--gray">
      <div class="container prose">
        <div class="block">
          <h2>$label 다른 철거 서비스</h2>
          <div class="chips"><a class="chip" href="$areaUrl">$label 철거 전체</a>$otherSvc</div>
        </div>
$sibSvcBlock
        <div class="block">
          <h2>$sname 서비스 자세히 보기</h2>
          <p><a href="$(ServiceUrl $svc)">$sname 서비스 안내 →</a></p>
        </div>
      </div>
    </section>
"@
      $ccrumbs = $crumbs + , @($sname, $url)
      # 검색에 남기는 지역×서비스 페이지: 서울 전체 + 실제 시공사례가 있는 곳
      # 나머지는 내용이 비슷한 페이지가 너무 많아지지 않도록 noindex (링크는 그대로 따라감)
      $hasCase = @($Cases | Where-Object { $_.Sido -eq $sd.Short -and $_.Area -eq $a -and $_.Svc.Slug -eq $svc.Slug }).Count -gt 0
      $comboIndex = ($sd.Short -eq '서울') -or $hasCase
      Write-Page $url (Layout @{
        Path = $url; Crumbs = $ccrumbs
        Title = "$label $sname | 무료 현장 견적 - 바른철거"
        Desc = "$full $sname 전문 바른철거. $($svc.Short) 연중무휴 상담 $Tel."
        H1 = "$label <em>$sname</em>"; Lead = $clead
        Body = $cbody; Where = "$label $sname"; NoIndex = (-not $comboIndex); GoogleNoIndex = (-not $hasCase)
      }) (-not $comboIndex) ($comboIndex -and -not $hasCase)
      $ComboCount++
      if ($comboIndex) { $ComboIndexed++ }
    }
  }
}

# ---------------------------------------------------------
# 6) 시공사례  /시공사례/, /시공사례/{서비스}/, /시공사례/{글}/
# ---------------------------------------------------------
$PerPage = 12

function Write-CaseList([string]$base, $crumbs, [string]$name, $list, [string]$current, [string]$desc) {
  $list = @($list)
  $pages = [Math]::Max(1, [Math]::Ceiling($list.Count / $PerPage))
  for ($p = 1; $p -le $pages; $p++) {
    $path = if ($p -eq 1) { $base } else { "$base$p/" }
    $slice = @($list | Select-Object -Skip (($p - 1) * $PerPage) -First $PerPage)
    $grid = if ($slice.Count) { CaseGrid-Html $slice } else { $CaseEmptyHtml }
    $pager = ''
    if ($pages -gt 1) {
      $links = for ($q = 1; $q -le $pages; $q++) {
        $href = if ($q -eq 1) { $base } else { "$base$q/" }
        if ($q -eq $p) { "<span class=""is-current"">$q</span>" } else { "<a href=""$href"">$q</a>" }
      }
      $pager = "        <nav class=""pager"" aria-label=""페이지"">$($links -join '')</nav>"
    }
    $body = @"
    <section class="section">
      <div class="container">
        $(CaseTabs-Html $current)
$grid
$pager
      </div>
    </section>
"@
    $suffix = if ($p -gt 1) { " ($p 페이지)" } else { '' }
    $pc = $crumbs
    if ($p -gt 1) { $pc = $crumbs + , @("$p 페이지", $path) }
    Write-Page $path (Layout @{
      Path = $path; Crumbs = $pc
      Title = "$name$suffix | 철거 현장 후기 - 바른철거"
      Desc = "$desc$suffix"
      H1 = $(if ($current) { "$name <em>시공사례</em>" } else { '<em>시공사례</em>' })
      Lead = '바른철거가 직접 작업한 현장의 사진과 작업 내용입니다.'
      Body = $body; Where = ''; NoIndex = ($list.Count -eq 0)
    }) ($list.Count -eq 0)
  }
}

$caseRoot = @(, @('시공사례', '/시공사례/'))
Write-CaseList '/시공사례/' $caseRoot '시공사례' $Cases '' '바른철거 철거 시공사례. 상가 원상복구, 아파트 철거, 인테리어 철거, 건물 해체 등 실제 작업 현장의 사진과 작업 내용을 확인하세요.'
foreach ($s in $Services) {
  $sn = $s.Name -replace ' · ', '·'
  Write-CaseList "/시공사례/$($s.Slug)/" ($caseRoot + , @($sn, "/시공사례/$($s.Slug)/")) "$sn" @($Cases | Where-Object { $_.Svc.Slug -eq $s.Slug }) $s.Slug "바른철거 $sn 시공사례. 실제 작업 현장의 사진과 작업 내용을 확인하세요."
}

foreach ($c in $Cases) {
  $sd = $c.SidoObj
  $info = @()
  if ($sd) {
    $areaUrl = AreaUrl $sd $c.Area
    $full = if ($sd.Short -eq '세종') { $sd.Full } else { "$($sd.Full) $($c.Area)" }
    $svcLink = "$areaUrl$($c.Svc.Slug)/"; $svcLinkText = "$($c.Label) $($c.SvcName) 안내 →"
    $info += "<div><dt>지역</dt><dd><a href=""$areaUrl"">$full</a></dd></div>"
  } else {
    $svcLink = ServiceUrl $c.Svc; $svcLinkText = "$($c.SvcName) 서비스 안내 →"
  }
  $info += "<div><dt>작업</dt><dd><a href=""$svcLink"">$($c.SvcName)</a></dd></div>"
  if ($c.Place) { $info += "<div><dt>현장</dt><dd>$($c.Place)</dd></div>" }
  if ($c.Size) { $info += "<div><dt>규모</dt><dd>$($c.Size)</dd></div>" }
  if ($c.Days) { $info += "<div><dt>작업 기간</dt><dd>$($c.Days)</dd></div>" }
  if ($c.Date) { $info += "<div><dt>작업일</dt><dd>$($c.Date -replace '-', '.')</dd></div>" }

  $hero = if ($c.Photos.Count) { "<img class=""case-post__hero"" src=""$($c.Photos[0])"" alt=""$($c.Title) 사진 1"">" } else { '' }
  $i = 1
  $gallery = if ($c.Photos.Count -gt 1) {
    $imgs = ($c.Photos | Select-Object -Skip 1 | ForEach-Object { $i++; "<img src=""$_"" alt=""$($c.Title) 사진 $i"" loading=""lazy"">" }) -join ''
    "<h2>현장 사진</h2><div class=""gallery"">$imgs</div>"
  } else { '' }
  $paras = ($c.Body | ForEach-Object { "<p>$_</p>" }) -join "`n          "
  $quote = if ($c.Comment) { "<blockquote class=""case-quote""><p>$($c.Comment)</p><cite>$((@($c.Label, '고객님') | Where-Object { $_ }) -join ' ')</cite></blockquote>" } else { '' }

  # 서울 출장 안내 (사무실 위치·출장 범위는 사실 정보. 현장 지역을 뜻하지 않음)
  $seoul = $Sidos | Where-Object { $_.Short -eq '서울' } | Select-Object -First 1
  $seoulChips = ($seoul.Areas | ForEach-Object { "<a class=""chip"" href=""$(AreaUrl $seoul $_)$($c.Svc.Slug)/"">$_</a>" }) -join ''
  $seoulHtml = @"
        <div class="case-area">
          <h2>서울 $($c.SvcName) 출장 안내</h2>
          <p>바른철거는 서울 동대문구 왕산로에 사무실이 있으며, 서울 25개 구 전 지역과 전국으로 출장합니다. 이 사례와 같은 $($c.SvcName) 작업을 아래 서울 지역별 페이지에서도 확인하실 수 있습니다. 상담 <a href="tel:010-3946-3614">010-3946-3614</a></p>
          <div class="chips">$seoulChips</div>
        </div>
"@

  $related = @($Cases | Where-Object { $_.Url -ne $c.Url -and $_.Svc.Slug -eq $c.Svc.Slug } | Select-Object -First 3)
  if ($related.Count -lt 3) { $related += @($Cases | Where-Object { $_.Url -ne $c.Url -and $_.Svc.Slug -ne $c.Svc.Slug } | Select-Object -First (3 - $related.Count)) }
  $relatedHtml = if ($related.Count) { @"
    <!--more-->
    <section class="section section--gray">
      <div class="container">
        <div class="section__head">
          <p class="section__eyebrow">MORE CASES</p>
          <h2 class="section__title">다른 시공사례</h2>
        </div>
$(CaseGrid-Html $related)
      </div>
    </section>
"@ } else { '' }

  $body = @"
    <section class="section">
      <div class="container case-post">
        $hero
        <dl class="case-info">$($info -join '')</dl>
        <div class="prose">
          $paras
          $gallery
          $quote
        </div>
        $(GuideLinks-Html $c.Svc.Slug "$($c.SvcName) 관련 가이드")
$seoulHtml
        <div class="case-post__links">
          <a href="/시공사례/" class="btn btn--outline">← 시공사례 목록</a>
          <a href="$svcLink" class="btn btn--outline">$svcLinkText</a>
        </div>
      </div>
    </section>
$relatedHtml
"@
  $jt = $c.Title -replace '\\', '' -replace '"', '\"'
  $dateLd = if ($c.Posted) { ',"datePublished":"' + $c.Posted + '"' } else { '' }
  $imgLd = if ($c.Photos.Count) { ",""image"":""$Site$(Enc $c.Photos[0])""" } else { '' }
  $ld = "  <script type=""application/ld+json"">{""@context"":""https://schema.org"",""@type"":""Article"",""headline"":""$jt""$dateLd$imgLd,""author"":{""@type"":""Organization"",""name"":""바른철거""},""publisher"":{""@type"":""Organization"",""name"":""바른철거"",""logo"":{""@type"":""ImageObject"",""url"":""$Site/images/logo.png""}},""mainEntityOfPage"":""$Site$(Enc $c.Url)""}</script>"

  Write-Page $c.Url (Layout @{
    Path = $c.Url
    Crumbs = @(@('시공사례', '/시공사례/'), @($c.SvcName, "/시공사례/$($c.Svc.Slug)/"), @($c.Title, $c.Url))
    Title = "$($c.Title) | 바른철거 시공사례"
    Desc = "$($c.Summary)"
    H1 = $c.Title; Lead = "<span class=""work__tag"">$($c.SvcName)</span>$($c.Meta)$(if ($c.Summary) { '<br>' + $c.Summary })"
    Body = $body; Where = $c.Label; ExtraHead = $ld
    Image = $(if ($c.Photos.Count) { $c.Photos[0] } else { '' })
  })
}

# 메인 페이지 시공사례 영역 (index.html 의 CASES:START ~ CASES:END 사이를 바꿈)
$homeCases = if ($Cases.Count) { CaseGrid-Html ($Cases | Select-Object -First 6) } else { $CaseEmptyHtml }
$homeBlock = @"
<!-- CASES:START (tools\build-pages.ps1 이 자동으로 채웁니다. 직접 고치지 마세요) -->
        $(CaseTabs-Html '')
$homeCases
        <div class="center-btn"><a href="/시공사례/" class="btn btn--dark">시공사례 전체 보기 →</a></div>
        <!-- CASES:END -->
"@
$indexText = [IO.File]::ReadAllText((Join-Path $Root 'index.html'), $Utf8)
$newIndex = [regex]::Replace($indexText, '(?s)<!-- CASES:START.*?<!-- CASES:END -->', { param($m) $homeBlock.Trim() })

# 메인 페이지 "철거 가이드 · 뉴스" 영역 (INFO:START ~ INFO:END)
$homeGuides = (@($Guides) | Select-Object -First 4 | ForEach-Object { "<li><a href=""$($_.Url)"">$($_.Title)</a></li>" }) -join ''
$homeNews = (@($News) | Select-Object -First 4 | ForEach-Object { "<li><a href=""$($_.Url)"">$($_.Title)</a><small>$($_.Date -replace '-', '.') · $($_.Source)</small></li>" }) -join ''
$infoBlock = @"
<!-- INFO:START (tools\build-pages.ps1 이 자동으로 채웁니다. 직접 고치지 마세요) -->
        <div class="section__head">
          <p class="section__eyebrow">GUIDE &amp; NEWS</p>
          <h2 class="section__title">철거 전에 알아 두면 좋은 정보</h2>
        </div>
        <div class="info-cols">
          <div class="info-col">
            <h3>철거 가이드</h3>
            <ul>$homeGuides</ul>
            <a href="/철거가이드/" class="info-col__more">가이드 전체 보기 →</a>
          </div>
          <div class="info-col">
            <h3>철거 뉴스</h3>
            <ul>$homeNews</ul>
            <a href="/뉴스/" class="info-col__more">뉴스 전체 보기 →</a>
          </div>
        </div>
        <!-- INFO:END -->
"@
$newIndex = [regex]::Replace($newIndex, '(?s)<!-- INFO:START.*?<!-- INFO:END -->', { param($m) $infoBlock.Trim() })
# 메인 페이지 footer 에도 가이드 링크
$newIndex = [regex]::Replace($newIndex, '(?s)\s*<p class="footer__links">.*?</p>', '')
$newIndex = $newIndex -replace '(<p class="footer__copy">)', "$FooterLinks`n      `$1"
if ($newIndex -eq $indexText -and $indexText -notmatch 'CASES:START') { Write-Warning 'index.html 에 CASES:START / CASES:END 표시가 없어 메인 시공사례를 바꾸지 못했습니다.' }
[IO.File]::WriteAllText((Join-Path $Out 'index.html'), $newIndex, $Utf8)

# ---------------------------------------------------------
# 6-1) 철거 가이드  /철거가이드/, /철거가이드/{글}/
# ---------------------------------------------------------
function GuideItem-Html($gd) {
  @"
          <a class="news-item" href="$($gd.Url)">
            <p class="news-item__meta">철거 가이드</p>
            <h3>$($gd.Title)</h3>
            <p>$($gd.Summary)</p>
          </a>
"@
}
if ($Guides.Count) {
  Write-Page '/철거가이드/' (Layout @{
    Path = '/철거가이드/'; Crumbs = @(, @('철거 가이드', '/철거가이드/'))
    Title = '철거 가이드 | 해체 허가·석면조사·폐기물 처리 안내 - 바른철거'
    Desc = '건물 해체 허가·신고 기준, 철거 전 석면조사, 철거 폐기물 5톤 기준 등 철거를 맡기기 전에 알아 두면 좋은 내용을 정리했습니다.'
    H1 = '<em>철거</em> 가이드'
    Lead = '철거를 맡기기 전에 알아 두면 좋은 절차와 기준을 쉽게 정리했습니다.'
    Body = @"
    <section class="section">
      <div class="container">
        <div class="news-list">
$((@($Guides) | ForEach-Object { GuideItem-Html $_ }) -join "`n")
        </div>
      </div>
    </section>
"@
    Where = ''
  })
}
foreach ($gd in $Guides) {
  $secs = foreach ($s in $gd.Sections) {
    $h = "<h2>$($s.H)</h2>"
    $ps = (@($s.P) | Where-Object { $_ } | ForEach-Object { "<p>$_</p>" }) -join ''
    $ls = if (@($s.L | Where-Object { $_ }).Count) { '<ul>' + ((@($s.L) | ForEach-Object { "<li>$_</li>" }) -join '') + '</ul>' } else { '' }
    # 기본은 문단 → 목록. ListFirst = $true 이면 목록 → 문단
    if ($s.ListFirst) { "$h$ls$ps" } else { "$h$ps$ls" }
  }
  $refs = if ($gd.Refs.Count) { '<p class="news-source">참고 자료<br>' + ((@($gd.Refs) | ForEach-Object { "· <a href=""$($_.Url)"" target=""_blank"" rel=""noopener nofollow"">$($_.Name) ↗</a>" }) -join '<br>') + '<br><small>법 기준과 지자체 절차는 바뀔 수 있습니다. 공사 전에 관할 기관에 꼭 확인해 주세요.</small></p>' } else { '' }
  $gsv = @(Get-GuideSvcs $gd)
  $same = @(); if ($gsv.Count) { $same = @($Guides | Where-Object { $_.Url -ne $gd.Url -and @(Get-GuideSvcs $_) -contains $gsv[0] }) }
  $others = @(@($same) + @($Guides | Where-Object { $_.Url -ne $gd.Url -and $same -notcontains $_ }) | Select-Object -First 5)
  $svcChips = ($gsv | ForEach-Object { $sv = $ServiceBySlug[$_]; "<a class=""chip"" href=""$(ServiceUrl $sv)"">$($sv.Name -replace ' · ', '·')</a>" }) -join ''
  $svcBlock = if ($svcChips) { "<div class=""case-area""><h2>관련 철거 서비스</h2><div class=""chips"">$svcChips</div></div>" } else { '' }
  $gCases = @(); if ($gsv.Count) { $gCases = @($Cases | Where-Object { $_.Svc.Slug -eq $gsv[0] } | Select-Object -First 3) }
  $gCasesHtml = if ($gCases.Count) { "<div class=""news-list--more""><h2>관련 시공사례</h2>`n$(CaseGrid-Html $gCases)</div>" } else { '' }
  $othersHtml = if ($others.Count) { "<div class=""news-list news-list--more""><h2>다른 철거 가이드</h2>$((@($others) | ForEach-Object { GuideItem-Html $_ }) -join '')</div>" } else { '' }
  $body = @"
    <section class="section">
      <div class="container case-post">
        <div class="prose">
          $($secs -join "`n          ")
          $refs
        </div>
        <div class="case-area"><h2>철거 상담</h2><p>현장 사진을 보내 주시면 필요한 절차와 예상 작업 범위를 안내해 드립니다. 서울 전 지역·전국 출장, 연중무휴 상담 <a href="tel:$Tel">$Tel</a></p></div>
        $svcBlock
        <!--more-->
        $gCasesHtml
        $othersHtml
        <div class="case-post__links">
          <a href="/철거가이드/" class="btn btn--outline">← 철거 가이드 목록</a>
          <a href="/시공사례/" class="btn btn--outline">바른철거 시공사례 보기 →</a>
        </div>
      </div>
    </section>
"@
  $jt = $gd.Title -replace '\\', '' -replace '"', '\"'
  $ld = "  <script type=""application/ld+json"">{""@context"":""https://schema.org"",""@type"":""Article"",""headline"":""$jt"",""datePublished"":""$($gd.Posted)"",""author"":{""@type"":""Organization"",""name"":""바른철거""},""publisher"":{""@type"":""Organization"",""name"":""바른철거"",""logo"":{""@type"":""ImageObject"",""url"":""$Site/images/logo.png""}},""mainEntityOfPage"":""$Site$(Enc $gd.Url)""}</script>"
  Write-Page $gd.Url (Layout @{
    Path = $gd.Url
    Crumbs = @(@('철거 가이드', '/철거가이드/'), @($gd.Title, $gd.Url))
    Title = "$($gd.Title) - 바른철거"
    Desc = $gd.Summary
    H1 = $gd.Title; Lead = "<span class=""work__tag"">철거 가이드</span><br>$($gd.Summary)"
    Body = $body; Where = ''; ExtraHead = $ld
  })
}

# ---------------------------------------------------------
# 6-2) 철거 뉴스  /뉴스/, /뉴스/{글}/
# ---------------------------------------------------------
function NewsItem-Html($n) {
  @"
          <a class="news-item" href="$($n.Url)">
            <p class="news-item__meta">$($n.Date -replace '-', '.') · $($n.Source)</p>
            <h3>$($n.Title)</h3>
            <p>$($n.Summary)</p>
          </a>
"@
}
$newsListHtml = if ($News.Count) { "        <div class=""news-list"">`n$((@($News) | ForEach-Object { NewsItem-Html $_ }) -join "`n")`n        </div>" } else { '<p class="empty-state">곧 철거 관련 소식을 올려 드리겠습니다.</p>' }
Write-Page '/뉴스/' (Layout @{
  Path = '/뉴스/'; Crumbs = @(, @('철거 뉴스', '/뉴스/'))
  Title = '철거 뉴스 | 해체공사·철거 관련 최신 소식 - 바른철거'
  Desc = '해체공사 안전 제도, 도시재생 철거, 철거부지 활용 등 언론에 보도된 철거 관련 소식을 바른철거가 정리해 드립니다.'
  H1 = '<em>철거</em> 뉴스'
  Lead = '언론에 보도된 철거·해체공사 관련 소식을 요약해 드립니다. 자세한 내용은 각 글의 원문 기사에서 확인하실 수 있습니다.'
  Body = @"
    <section class="section">
      <div class="container">
$newsListHtml
      </div>
    </section>
"@
  Where = ''; NoIndex = ($News.Count -eq 0)
}) ($News.Count -eq 0)

foreach ($n in $News) {
  $pts = ($n.Points | ForEach-Object { "<li>$_</li>" }) -join "`n            "
  $note = if ($n.Note) { "<div class=""case-area""><h2>바른철거 한마디</h2><p>$($n.Note)</p><p>철거 상담 <a href=""tel:$Tel"">$Tel</a> · 서울 전 지역·전국 출장</p></div>" } else { '' }
  $others = @($News | Where-Object { $_.Url -ne $n.Url } | Select-Object -First 4)
  $othersHtml = if ($others.Count) { "<div class=""news-list news-list--more""><h2>다른 철거 뉴스</h2>$((@($others) | ForEach-Object { NewsItem-Html $_ }) -join '')</div>" } else { '' }
  $body = @"
    <section class="section">
      <div class="container case-post">
        <dl class="case-info"><div><dt>보도</dt><dd>$($n.Source)</dd></div><div><dt>기사 날짜</dt><dd>$($n.Date -replace '-', '.')</dd></div></dl>
        <div class="prose">
          <h2>기사 요약</h2>
          <ul>
            $pts
          </ul>
          <p class="news-source">출처: $($n.Source) · <a href="$($n.SrcUrl)" target="_blank" rel="noopener nofollow">원문 기사 보기 ↗</a><br><small>위 내용은 바른철거가 원문 기사를 요약한 것입니다. 정확한 내용은 원문을 확인해 주세요.</small></p>
        </div>
        $note
        <!--more-->
        $othersHtml
        <div class="case-post__links">
          <a href="/뉴스/" class="btn btn--outline">← 철거 뉴스 목록</a>
          <a href="/시공사례/" class="btn btn--outline">바른철거 시공사례 보기 →</a>
        </div>
      </div>
    </section>
"@
  $jt = $n.Title -replace '\\', '' -replace '"', '\"'
  $ld = "  <script type=""application/ld+json"">{""@context"":""https://schema.org"",""@type"":""Article"",""headline"":""$jt"",""datePublished"":""$(if ($n.Posted) { $n.Posted } else { $n.Date })"",""author"":{""@type"":""Organization"",""name"":""바른철거""},""publisher"":{""@type"":""Organization"",""name"":""바른철거"",""logo"":{""@type"":""ImageObject"",""url"":""$Site/images/logo.png""}},""isBasedOn"":""$($n.SrcUrl)"",""mainEntityOfPage"":""$Site$(Enc $n.Url)""}</script>"
  Write-Page $n.Url (Layout @{
    Path = $n.Url
    Crumbs = @(@('철거 뉴스', '/뉴스/'), @($n.Title, $n.Url))
    Title = "$($n.Title) - 바른철거"
    Desc = $n.Summary
    H1 = $n.Title; Lead = "<span class=""work__tag"">철거 뉴스</span>$($n.Date -replace '-', '.') · $($n.Source)<br>$($n.Summary)"
    Body = $body; Where = ''; ExtraHead = $ld
  })
}

# ---------------------------------------------------------
# 6-4) 회사 소개  /회사소개/  (사실 정보만 적습니다)
# ---------------------------------------------------------
$svcLis = (@($Services) | ForEach-Object { "<li><a href=""$(ServiceUrl $_)"">$($_.Name)</a> - $($_.Short)</li>" }) -join ''
$aboutBody = @"
    <section class="section">
      <div class="container case-post">
        <dl class="case-info">
          <div><dt>상호</dt><dd>바른철거</dd></div>
          <div><dt>대표</dt><dd>남성엽</dd></div>
          <div><dt>주소</dt><dd>서울 동대문구 왕산로 25</dd></div>
          <div><dt>전화</dt><dd><a href="tel:$Tel">$Tel</a></dd></div>
          <div><dt>상담</dt><dd>연중무휴</dd></div>
          <div><dt>출장 지역</dt><dd>서울 전 지역·전국</dd></div>
        </dl>
        <div class="prose">
          <h2>하는 일</h2>
          <ul>$svcLis</ul>
          <h2>일하는 방식</h2>
          <ul>
            <li>현장을 직접 보고 철거 범위와 폐기물 처리까지 항목별로 적은 견적을 드립니다.</li>
            <li>견적을 드린 뒤에는 작업 중 임의로 금액을 올리지 않습니다.</li>
            <li>보양과 분진·소음 관리로 이웃과 건물 피해를 줄입니다.</li>
            <li>폐기물은 종류별로 나눠 적법하게 처리합니다.</li>
          </ul>
          <h2>더 보기</h2>
          <ul>
            <li><a href="/시공사례/">시공사례 $($Cases.Count)건</a> - 직접 작업한 현장의 사진과 작업 내용</li>
            <li><a href="/철거가이드/">철거 가이드 $($Guides.Count)편</a> - 해체 허가, 석면조사, 폐기물 처리 등 철거 전에 알아 둘 내용</li>
          </ul>
        </div>
      </div>
    </section>
"@
Write-Page '/회사소개/' (Layout @{
  Path = '/회사소개/'; Crumbs = @(, @('회사 소개', '/회사소개/'))
  Title = '회사 소개 | 철거업체 바른철거 (서울 동대문구)'
  Desc = "바른철거는 서울 동대문구 왕산로에 있는 철거업체입니다. 상가 원상복구, 인테리어 내부철거, 아파트·주택 철거, 건물 해체, 콘크리트 부분철거, 폐기물 처리. 상담 $Tel."
  H1 = '바른철거 <em>회사 소개</em>'; Lead = '서울 동대문구에 사무실을 둔 철거 전문 업체입니다. 서울 전 지역과 전국으로 출장합니다.'
  Body = $aboutBody; Where = ''
  ExtraHead = "  <script type=""application/ld+json"">{""@context"":""https://schema.org"",""@type"":""AboutPage"",""url"":""$Site$(Enc '/회사소개/')"",""about"":{""@id"":""$Site/#business""}}</script>"
})

# ---------------------------------------------------------
# 6-3) 404.html  (없는 주소로 들어온 방문자 안내)
# ---------------------------------------------------------
$nf = Layout @{
  Path = '/404.html'; Crumbs = @(); NoIndex = $true
  Title = '페이지를 찾을 수 없습니다 - 바른철거'; Desc = '주소가 바뀌었거나 없는 페이지입니다.'
  H1 = '페이지를 찾을 수 없습니다'; Lead = '주소가 바뀌었거나 없는 페이지입니다. 아래에서 찾으시는 내용을 선택해 주세요.'
  Body = "    <section class=""section""><div class=""container"">`n$(ServiceCards-Html '')`n    </div></section>"; Where = ''
}
[IO.File]::WriteAllText((Join-Path $Out '404.html'), $nf, $Utf8)

# ---------------------------------------------------------
# 7) rss.xml  (네이버 서치어드바이저 RSS 제출용: 시공사례 + 서비스 안내)
# ---------------------------------------------------------
function Rss-Date([string]$d) {
  if (-not $d) { return '' }
  ([DateTime]::ParseExact($d, 'yyyy-MM-dd', $null)).ToString('ddd, dd MMM yyyy 09:00:00 +0900', [Globalization.CultureInfo]::InvariantCulture)
}
function Xml-Esc([string]$s) { [Security.SecurityElement]::Escape($s) }
$items = @()
foreach ($c in $Cases) {
  $pd = if ($c.Posted) { $c.Posted } else { $c.Date }
  $items += [pscustomobject]@{ Title = $c.Title; Url = $c.Url; Desc = $c.Summary; Date = $pd; Cat = $c.SvcName }
}
foreach ($gd in $Guides) {
  $items += [pscustomobject]@{ Title = $gd.Title; Url = $gd.Url; Desc = $gd.Summary; Date = $gd.Posted; Cat = '철거 가이드' }
}
foreach ($n in $News) {
  $items +=[pscustomobject]@{ Title = $n.Title; Url = $n.Url; Desc = $n.Summary; Date = $(if ($n.Posted) { $n.Posted } else { $n.Date }); Cat = '철거 뉴스' }
}
foreach ($s in $Services) {
  $items += [pscustomobject]@{ Title = "$($s.Name -replace ' · ', '·') 서비스 안내"; Url = (ServiceUrl $s); Desc = $s.Lead; Date = $ServicesPosted; Cat = '서비스' }
}
$rss = New-Object System.Text.StringBuilder
[void]$rss.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$rss.AppendLine('<rss version="2.0"><channel>')
[void]$rss.AppendLine("<title>바른철거 - 철거 시공사례</title><link>$Site/</link><description>상가 원상복구, 인테리어 철거, 건물 해체 등 바른철거 철거 시공사례와 서비스 안내</description><language>ko</language><lastBuildDate>$(Rss-Date $Today)</lastBuildDate>")
foreach ($it in ($items | Sort-Object @{ Expression = { $_.Date }; Descending = $true })) {
  $u = $Site + (Enc $it.Url)
  $pub = if ($it.Date) { "<pubDate>$(Rss-Date $it.Date)</pubDate>" } else { '' }
  [void]$rss.AppendLine("<item><title>$(Xml-Esc $it.Title)</title><link>$u</link><guid isPermaLink=""true"">$u</guid><description>$(Xml-Esc $it.Desc)</description><category>$(Xml-Esc $it.Cat)</category>$pub</item>")
}
[void]$rss.AppendLine('</channel></rss>')
[IO.File]::WriteAllText((Join-Path $Out 'rss.xml'), $rss.ToString(), $Utf8)

# ---------------------------------------------------------
# 8) sitemap.xml
# ---------------------------------------------------------
$urls = @('/') + $Sitemap; $allUrls = @($urls) + @($SitemapNaver)
$PageHash['/'] = Get-PageHash $newIndex
# tools\lastmod.tsv : 페이지별 (주소, 내용 지문, 마지막 수정일). 자동으로 관리되니 직접 고치지 마세요.
$LastmodFile = Join-Path $PSScriptRoot 'lastmod.tsv'
$Lastmod = @{}; $oldMod = @{}
if (Test-Path $LastmodFile) {
  foreach ($line in [IO.File]::ReadAllLines($LastmodFile, $Utf8)) { $x = $line.Split("`t"); if ($x.Count -eq 3) { $oldMod[$x[0]] = $x } }
}
foreach ($u in $allUrls) {
  $Lastmod[$u] = if ($oldMod.ContainsKey($u) -and $oldMod[$u][1] -eq $PageHash[$u]) { $oldMod[$u][2] } else { $Today }
}
if ($Out -eq $Root) { [IO.File]::WriteAllLines($LastmodFile, [string[]]@($allUrls | ForEach-Object { "$_`t$($PageHash[$_])`t$($Lastmod[$_])" }), $Utf8) }
$CaseImg = @{}
foreach ($c in $Cases) { if ($c.Photos.Count) { $CaseImg[$c.Url] = $c.Photos } }
function Build-Sitemap($list) {
$xml = New-Object System.Text.StringBuilder
[void]$xml.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$xml.AppendLine('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">')
foreach ($u in $list) {
  $pri = if ($u -eq '/') { '1.0' } elseif ($u -match '^/서비스/') { '0.8' } elseif (($u.Trim('/').Split('/')).Count -le 2) { '0.7' } elseif (($u.Trim('/').Split('/')).Count -eq 3) { '0.6' } else { '0.5' }
  $imgs = if ($CaseImg.ContainsKey($u)) { ($CaseImg[$u] | ForEach-Object { "<image:image><image:loc>$Site$(Enc $_)</image:loc></image:image>" }) -join '' } else { '' }
  [void]$xml.AppendLine("  <url><loc>$Site$(Enc $u)</loc><lastmod>$($Lastmod[$u])</lastmod><priority>$pri</priority>$imgs</url>")
}
[void]$xml.AppendLine('</urlset>')
$xml.ToString()
}
[IO.File]::WriteAllText((Join-Path $Out 'sitemap.xml'), (Build-Sitemap $urls), $Utf8)
[IO.File]::WriteAllText((Join-Path $Out 'sitemap-naver.xml'), (Build-Sitemap $allUrls), $Utf8)

Write-Host "완료: sitemap URL $($urls.Count)개 (네이버용 $($allUrls.Count)개) / 지역×서비스 $($ComboCount)개 중 검색 노출 $($ComboIndexed)개 (나머지 noindex)"
