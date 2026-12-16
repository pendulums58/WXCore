# 안드로이드 APK 만들기(arm64). Gradle 없이 SDK 도구로 직접 묶는다.
#
#   powershell -ExecutionPolicy Bypass -File tools/android_build.ps1 [-Sdk D:\Android\Sdk] [-Work D:\wxa]
#
# 먼저 있어야 하는 것:
#   - Android SDK(platform-tools, platforms;android-35, build-tools, ndk)와 JDK
#   - dist\BatoruPath-<버전>.zip (tools/release.ps1이 만든 풀버전. exe·dll만 빼고 APK의 data.zip에 넣는다)
# 만드는 것: dist\BatoruPath-<버전>.apk
# 작업 폴더($Work)는 짧은 경로로(vcpkg 빌드가 깊은 경로에서 실패한다). 서명 키($KeyStore)를 잃으면
# 다음 APK를 덮어 설치할 수 없다(지우고 다시 깔아야 하고, 그러면 폰의 덱·설정이 지워진다)
param(
  [string]$Sdk = 'D:\Android\Sdk',
  [string]$Work = 'D:\wxa',
  [string]$KeyStore = 'D:\Android\batoru_path.keystore'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.Drawing

$root = Split-Path $PSScriptRoot -Parent
$ver = (Select-String -Path "$root\CMakeLists.txt" -Pattern 'project\(wxcore VERSION ([0-9.]+)').Matches[0].Groups[1].Value
$v = $ver.Split('.')
$code = [int]$v[0] * 10000 + [int]$v[1] * 100 + [int]$v[2]
$full = "$root\dist\BatoruPath-$ver.zip"
if (-not (Test-Path $full)) { throw "$full 이 없다: tools/release.ps1을 먼저 돌린다" }

function Run { param($exe) & $exe @args; if ($LASTEXITCODE -ne 0) { throw "실패: $exe" } }

$ndk = (Get-ChildItem "$Sdk\ndk" | Sort-Object Name | Select-Object -Last 1).FullName
$bt = (Get-ChildItem "$Sdk\build-tools" | Sort-Object Name | Select-Object -Last 1).FullName
$jar = (Get-ChildItem "$Sdk\platforms" | Sort-Object Name | Select-Object -Last 1).FullName + '\android.jar'
$jdk = ((cmd /c 'java -XshowSettings:properties -version 2>&1') -match 'java\.home')[0].ToString().Split('=')[1].Trim()
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -property installationPath
$cmake = "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
$ninja = "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe"
Write-Host "버전 $ver ($code), NDK $ndk"

# ── 네이티브 빌드(vcpkg 의존성 포함) ──
New-Item -ItemType Directory -Force "$Work\dl", "$Work\cache" | Out-Null
$env:ANDROID_NDK_HOME = $ndk
$env:VCPKG_ROOT = "$vs\VC\vcpkg"
$env:VCPKG_DOWNLOADS = "$Work\dl"
$env:VCPKG_DEFAULT_BINARY_CACHE = "$Work\cache"
$w = $Work -replace '\\', '/'
Run $cmake -S $root -B "$Work\build" -G Ninja "-DCMAKE_MAKE_PROGRAM=$ninja" -DCMAKE_BUILD_TYPE=Release `
  "-DCMAKE_TOOLCHAIN_FILE=$env:VCPKG_ROOT\scripts\buildsystems\vcpkg.cmake" `
  "-DVCPKG_CHAINLOAD_TOOLCHAIN_FILE=$ndk\build\cmake\android.toolchain.cmake" `
  -DVCPKG_TARGET_TRIPLET=arm64-android "-DVCPKG_INSTALLED_DIR=$w/vcpkg_installed" `
  "-DVCPKG_INSTALL_OPTIONS=--x-buildtrees-root=$w/bt;--x-packages-root=$w/pkgs" `
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-28 -DANDROID_STL=c++_shared -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON
Run $cmake --build "$Work\build" --target wx_frame

# ── APK 재료 ──
$apk = "$Work\apk"
if (Test-Path $apk) { Remove-Item -Recurse -Force $apk }
New-Item -ItemType Directory -Force "$apk\data", "$apk\assets", "$apk\classes", "$apk\dex", "$apk\res\mipmap-xxxhdpi", "$apk\lib\arm64-v8a" | Out-Null

# 데이터: 클라이언트 폴더에서 Windows 실행 파일만 빼고 + 인증서 묶음(OpenSSL이 안드로이드 인증서 저장소를 못 읽는다)
# 원본은 풀버전 zip이다. dist\BatoruPath 폴더는 실행해 보면 repositories/(비공개 카드 DB)·pics/가 생겨서 쓰지 않는다
[IO.Compression.ZipFile]::ExtractToDirectory($full, "$apk\data")
Remove-Item "$apk\data\*.exe", "$apk\data\*.dll"
if (-not (Test-Path "$Work\dl\cacert.pem")) { Run curl.exe -sSfL -o "$Work\dl\cacert.pem" https://curl.se/ca/cacert.pem }
Copy-Item "$Work\dl\cacert.pem" "$apk\data"
# 글꼴: Noto Sans KR·JP(SIL OFL 1.1, 라이선스 문서를 같이 넣는다). 기기 글꼴은 믿을 수 없다(frame/main.cpp load_fonts)
New-Item -ItemType Directory -Force "$apk\data\fonts" | Out-Null
$noto = 'https://raw.githubusercontent.com/notofonts/noto-cjk/Sans2.004'
foreach ($f in @(
    @('NotoSansKR-Regular.otf', "$noto/Sans/SubsetOTF/KR/NotoSansKR-Regular.otf", '69975A0AC8472717870AEFEAB0A4D52739308D90856B9955313B2AD5E0148D68'),
    @('NotoSansJP-Regular.otf', "$noto/Sans/SubsetOTF/JP/NotoSansJP-Regular.otf", 'DFF723BA59D57D136764A04B9B2D03205544F7CD785A711442D6D2D085AC5073'),
    @('NotoSans-LICENSE.txt', "$noto/LICENSE", ''))) {
  $to = "$Work\dl\" + $f[0]
  if (-not (Test-Path $to)) { Run curl.exe -sSfL -o $to $f[1] }
  if ($f[2] -and (Get-FileHash $to).Hash -ne $f[2]) { throw "글꼴이 다르다(받다가 깨졌나?): $to" }
  Copy-Item $to "$apk\data\fonts"
}
[IO.Compression.ZipFile]::CreateFromDirectory("$apk\data", "$apk\assets\data.zip")

# 아이콘(assets/icon.png → 192px)
$src = [Drawing.Image]::FromFile("$root\assets\icon.png")
$icon = New-Object Drawing.Bitmap $src, 192, 192
$icon.Save("$apk\res\mipmap-xxxhdpi\ic_launcher.png", [Drawing.Imaging.ImageFormat]::Png)
$icon.Dispose(); $src.Dispose()

# 자바: SDL의 액티비티(vcpkg가 받은 SDL 소스에서. 네이티브 SDL과 버전이 같아야 한다) + android/src
$sdlJava = Get-ChildItem "$Work\bt\sdl3\src" -Recurse -Directory -Filter 'java' |
  Where-Object { $_.FullName -like '*android-project\app\src\main\java' } | Select-Object -First 1
if (-not $sdlJava) { throw "SDL 자바 소스가 없다: $Work\bt\sdl3\src (지우고 다시 빌드해 vcpkg가 소스를 받게 한다)" }
$sources = @(Get-ChildItem $sdlJava.FullName, "$root\android\src" -Recurse -Filter *.java | ForEach-Object { '"' + ($_.FullName -replace '\\', '/') + '"' })
[IO.File]::WriteAllLines("$apk\sources.txt", $sources, (New-Object Text.UTF8Encoding $false))
Run "$jdk\bin\javac.exe" --release 11 -nowarn -encoding UTF-8 -cp $jar -d "$apk\classes" "@$apk\sources.txt"
Run "$jdk\bin\jar.exe" cf "$apk\classes.jar" -C "$apk\classes" .
Run "$bt\d8.bat" --release --lib $jar --min-api 28 --output "$apk\dex" "$apk\classes.jar"

# ── 묶기 → 정렬 → 서명 ──
Run "$bt\aapt2.exe" compile --dir "$apk\res" -o "$apk\res.zip"
Run "$bt\aapt2.exe" link -o "$apk\base.apk" --manifest "$root\android\AndroidManifest.xml" -I $jar -A "$apk\assets" `
  --min-sdk-version 28 --target-sdk-version 35 --version-code $code --version-name $ver "$apk\res.zip"
# vcpkg의 안드로이드 triplet이 c++_shared라 libc++_shared.so도 같이 넣는다
Copy-Item "$Work\build\frame\libmain.so", "$Work\build\frame\libwxcore.so", "$ndk\toolchains\llvm\prebuilt\windows-x86_64\sysroot\usr\lib\aarch64-linux-android\libc++_shared.so" "$apk\lib\arm64-v8a"
Run "$ndk\toolchains\llvm\prebuilt\windows-x86_64\bin\llvm-strip.exe" --strip-unneeded (Get-ChildItem "$apk\lib\arm64-v8a").FullName  # 디버그 기호를 뗀다
$zip = [IO.Compression.ZipFile]::Open("$apk\base.apk", 'Update')
try {
  [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, "$apk\dex\classes.dex", 'classes.dex')
  foreach ($so in Get-ChildItem "$apk\lib\arm64-v8a") {
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $so.FullName, "lib/arm64-v8a/$($so.Name)")
  }
} finally { $zip.Dispose() }

if (-not (Test-Path $KeyStore)) {
  Run "$jdk\bin\keytool.exe" -genkeypair -keystore $KeyStore -storepass android -keypass android -alias batoru `
    -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=BatoruPath'
  Write-Warning "서명 키를 새로 만들었다: $KeyStore (잃어버리면 덮어 설치가 안 된다. 백업해 둔다)"
}
$out = "$root\dist\BatoruPath-$ver.apk"
Run "$bt\zipalign.exe" -f 4 "$apk\base.apk" "$apk\aligned.apk"
$env:JAVA_HOME = $jdk
Run "$bt\apksigner.bat" sign --ks $KeyStore --ks-pass pass:android --key-pass pass:android --out $out "$apk\aligned.apk"
Remove-Item "$out.idsig" -ErrorAction SilentlyContinue
Write-Host "완료: $out ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)"
# 폰의 새 버전 알림: update.json에 APK 주소를 적는다(없으면 폰은 알리지 않는다). 릴리즈에 APK도 같이 올려야 한다
$uj = "$root\dist\update.json"
if (Test-Path $uj) {
  $u = Get-Content $uj -Raw -Encoding UTF8 | ConvertFrom-Json
  if ($u.version -eq $ver) {
    $u | Add-Member -Force apk "https://github.com/pendulums58/WXCore/releases/download/v$ver/BatoruPath-$ver.apk"
    [IO.File]::WriteAllText($uj, ($u | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding $false))
  }
}
Write-Host "설치: $Sdk\platform-tools\adb.exe install -r `"$out`""
