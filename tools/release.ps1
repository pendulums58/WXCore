# 릴리즈 묶음 만들기(로컬만). GitHub에 올리는 일은 하지 않는다.
#
#   powershell -ExecutionPolicy Bypass -File tools/release.ps1 [-SkipBuild]
#
# 만드는 것(dist/):
#   BatoruPath/             클라이언트 폴더(Release exe·DLL·동봉 코어, config/, formats/, lang/의 화면 문구)
#   BatoruPath-<버전>.zip    풀버전(처음 설치). 업데이트 zip + 기본 화면 그림 textures/·소리 sounds/
#   BatoruPath-<버전>-update.zip  업데이트(update.json이 가리킨다). 화면 그림·소리는 없다. 덱은 AI 덱(decks/AI_*.json, executor와 짝)만 넣는다
#                           (나머지 decks/는 스크립트 시험 덱이라 배포에 의미 없음, 사용자 결정 2026-12-03)
#   update.json             {"version", "files":[{name,url,md5}]}  → 릴리즈 자산으로 올린다
#   repo_core/bin/          코어 저장소(WXCore_Core)에 올릴 wxcore.dll
#   repo_carddb/            카드 DB 저장소(WXCore_CardDB, 비공개)에 올릴 wixoss.db·script/·formats/·lang/(클래스 이름)·icons/(있으면).
#                           실제로 올리는 건 tools/push_carddb.py, 그림은 tools/push_pics.py(WXCore_Pics)
# 버전은 CMakeLists.txt의 project(VERSION)
param([switch]$SkipBuild)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$root = Split-Path $PSScriptRoot -Parent
$owner = 'pendulums58'
$ver = (Select-String -Path "$root\CMakeLists.txt" -Pattern 'project\(wxcore VERSION ([0-9.]+)').Matches[0].Groups[1].Value
Write-Host "버전 $ver"

if (-not $SkipBuild) {
  $vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -property installationPath
  $cm = (Get-ChildItem "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe").FullName
  & $cm --preset msvc
  if ($LASTEXITCODE -ne 0) { throw 'configure 실패' }
  & $cm --build --preset release
  if ($LASTEXITCODE -ne 0) { throw '빌드 실패' }
}
$bin = "$root\build\msvc\frame\Release"
if (-not (Test-Path "$bin\batoru_path.exe")) { throw "Release 빌드가 없다: $bin" }

$dist = "$root\dist"
if (Test-Path $dist) { Remove-Item -Recurse -Force $dist }
New-Item -ItemType Directory -Force $dist | Out-Null

# ── 클라이언트 ──
$client = "$dist\BatoruPath"
New-Item -ItemType Directory -Force "$client\config", "$client\formats", "$client\lflist" | Out-Null
Copy-Item "$bin\batoru_path.exe", "$bin\*.dll" $client
# VC++ 런타임을 같이 넣는다(재배포 패키지를 안 깐 PC에서 「VCRUNTIME140.dll이 없다」며 안 켜진다).
# exe·DLL이 쓰는 건 이 셋뿐(dumpbin /dependents). UCRT(api-ms-win-crt-*)는 Windows 10부터 기본
$vsdir = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -property installationPath
$crt = (Get-ChildItem "$vsdir\VC\Redist\MSVC\*\x64\Microsoft.VC14*.CRT" | Sort-Object FullName | Select-Object -Last 1).FullName
foreach ($f in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') { Copy-Item "$crt\$f" $client }
# 예전 이름 wx_frame.exe(0.13.22까지)는 0.15.5부터 넣지 않는다(사용자 결정 2026-12-12)
Copy-Item "$root\formats\*.lua" "$client\formats"
Copy-Item "$root\lflist\*.json" "$client\lflist"
# 화면 문구(lang/<언어>/strings.conf의 프레임 블록만. 클래스 이름은 카드 DB 저장소에)
& python "$root\tools\lang_blocks.py" "프레임" $client
if ($LASTEXITCODE -ne 0) { throw "lang_blocks.py 프레임 실패" }
# AI와 대전의 가중치(없으면 AI가 기본값을 쓴다)
New-Item -ItemType Directory -Force "$client\ai\data" | Out-Null
Copy-Item "$root\ai\data\weights.json" "$client\ai\data"
# 카드 점수표(갈라 보기로 배운 행동 점수, 없으면 AI가 쓰지 않는다)
Copy-Item "$root\ai\data\card_values.json" "$client\ai\data"
# 행동 태그(고르기가 하는 일, wx_runner --learn-tags. 없으면 AI가 힌트 칸만 쓴다)
if (Test-Path "$root\ai\data\action_tags.json") { Copy-Item "$root\ai\data\action_tags.json" "$client\ai\data" }
# 행동 이득 모델(wx_runner --fit-model, 없으면 AI가 쓰지 않는다)
if (Test-Path "$root\ai\data\action_model.json") { Copy-Item "$root\ai\data\action_model.json" "$client\ai\data" }
# 신경망 정책(nn/ppo.py, 있으면 AI가 위 판단 대신 쓴다). policy.pt는 학습용이라 넣지 않는다
if (Test-Path "$root\ai\data\policy.wxn") { Copy-Item "$root\ai\data\policy.wxn" "$client\ai\data" }
# 덱 전용 로직(executor)
New-Item -ItemType Directory -Force "$client\ai\executors" | Out-Null
Copy-Item "$root\ai\executors\*.lua" "$client\ai\executors"
# AI 덱(「AI와 대전」의 상대 덱, 같은 이름의 executor가 붙는다). 업데이트 때마다 덮어쓴다
New-Item -ItemType Directory -Force "$client\decks" | Out-Null
Copy-Item "$root\decks\AI_*.json" "$client\decks"
# 기본 프사·SD 캐릭터(assets/avatars·assets/sd, git에 없음 → avatars/·sd/). 이름이 basic_*라 사용자 그림을 덮지 않으므로 업데이트 zip에도 넣는다
foreach ($dir in 'avatars', 'sd') {
  New-Item -ItemType Directory -Force "$client\$dir" | Out-Null
  if (Test-Path "$root\assets\$dir") { Copy-Item "$root\assets\$dir\*" "$client\$dir" -Recurse -Force }  # sd/dialogue/예시.txt도
  else { Write-Warning "assets\$dir 없음: 기본 그림이 빠진다" }
}
# 업데이트 주소를 채운다(최신 릴리즈의 update.json)
$cfg = Get-Content "$root\config\configs.json" -Raw -Encoding UTF8
$cfg = $cfg -replace '"update_url":\s*"[^"]*"', ('"update_url": "https://github.com/' + $owner + '/WXCore/releases/latest/download/update.json"')
[IO.File]::WriteAllText("$client\config\configs.json", $cfg, (New-Object Text.UTF8Encoding $false))

# 업데이트 zip: 화면 그림 없이. 업데이트가 사용자가 바꾸거나 지운 textures/를 건드리지 않는다
$zip = "BatoruPath-$ver-update.zip"
[IO.Compression.ZipFile]::CreateFromDirectory($client, "$dist\$zip")
# 풀버전 zip(처음 받는 사람용): 기본 화면 그림(assets/textures/<자리>.png|jpg, git에 없음 → textures/)과 사용자 그림 자리 폴더 textures/<자리>/
New-Item -ItemType Directory -Force "$client\textures" | Out-Null
if (Test-Path "$root\assets\textures") { Copy-Item "$root\assets\textures\*" "$client\textures" }
else { Write-Warning "assets\textures 없음: 풀버전에 기본 화면 그림이 빠진다" }
foreach ($slot in 'bg', 'menu_bg', 'deck_bg', 'cover', 'cover_lrig') { New-Item -ItemType Directory -Force "$client\textures\$slot" | Out-Null }
# 기본 소리(assets/sounds/<자리>.ogg|wav|mp3, git에 없음 → sounds/), BGM 상황 폴더 sounds/bgm/<상황>/(기본 곡 없음)
foreach ($b in 'menu', 'deck', 'normal', 'advantage', 'disadvantage') { New-Item -ItemType Directory -Force "$client\sounds\bgm\$b" | Out-Null }
if (Test-Path "$root\assets\sounds") { Copy-Item "$root\assets\sounds\*" "$client\sounds" -Exclude 'bgm' }
$full = "BatoruPath-$ver.zip"
[IO.Compression.ZipFile]::CreateFromDirectory($client, "$dist\$full")

$md5 = (Get-FileHash -Algorithm MD5 "$dist\$zip").Hash.ToLower()
$update = @{
  version = $ver
  files = @(@{ name = $zip; url = "https://github.com/$owner/WXCore/releases/download/v$ver/$zip"; md5 = $md5 })
} | ConvertTo-Json -Depth 4
[IO.File]::WriteAllText("$dist\update.json", $update, (New-Object Text.UTF8Encoding $false))

# ── 코어 저장소 ──
New-Item -ItemType Directory -Force "$dist\repo_core\bin" | Out-Null
Copy-Item "$bin\wxcore.dll" "$dist\repo_core\bin"

# ── 카드 DB 저장소 ──
$db = "$dist\repo_carddb"
New-Item -ItemType Directory -Force "$db\script", "$db\formats", "$db\lflist" | Out-Null
Copy-Item "$root\wixoss.db" $db
Copy-Item "$root\script\*.lua" "$db\script"
Copy-Item "$root\formats\*.lua" "$db\formats"
Copy-Item "$root\lflist\*.json" "$db\lflist"
# 클래스·루리그 타입·카드군 이름(lang/<언어>/strings.conf의 클래스 블록만)
& python "$root\tools\lang_blocks.py" "클래스" $db
if ($LASTEXITCODE -ne 0) { throw "lang_blocks.py 클래스 실패" }
# 언어별 DB의 일본어판·영어판(wixoss.db는 한국어판)
foreach ($l in "ja", "en") {
  New-Item -ItemType Directory -Force "$db\lang\$l" | Out-Null
  Copy-Item "$root\lang\$l\wixoss.db" "$db\lang\$l\wixoss.db"
}
# 텍스트 아이콘(tools/copy_icons.py로 만든 최상단 icons/)
if (Test-Path "$root\icons\icons.json") { Copy-Item -Recurse "$root\icons" "$db\icons" }
# 언어판 아이콘 그림(tools/make_icons_ko.py·make_icons_en.py → copy_icons.py)
foreach ($l in "ko", "en") {
  if (Test-Path "$root\lang\$l\icons") { Copy-Item -Recurse "$root\lang\$l\icons" "$db\lang\$l\icons" }
}

Write-Host "완료: $dist"
Write-Host "  $full(풀버전), $zip(업데이트, md5 $md5)"
Write-Host "  update.json, repo_core\, repo_carddb\"
