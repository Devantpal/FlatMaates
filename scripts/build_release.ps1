param(
  [switch]$SkipClean
)

$ErrorActionPreference = 'Stop'

$supabaseUrl = if ($env:SUPABASE_URL) { $env:SUPABASE_URL } else { 'https://qhffrpqgsjvvqjetfenc.supabase.co' }
$supabaseKey = $env:SUPABASE_ANON_KEY

if ([string]::IsNullOrWhiteSpace($supabaseKey)) {
  $prevPref = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $keysJson = (npx supabase projects api-keys --remote=qhffrpqgsjvvqjetfenc -o json 2>$null)
  $ErrorActionPreference = $prevPref
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($keysJson)) {
    throw 'Unable to retrieve Supabase publishable/anon key. Set SUPABASE_ANON_KEY or authenticate Supabase CLI.'
  }
  $keys = $keysJson | ConvertFrom-Json
  $pub = ($keys | Where-Object { $_.type -eq 'publishable' } | Select-Object -First 1).api_key
  $anon = ($keys | Where-Object { $_.name -eq 'anon' } | Select-Object -First 1).api_key
  $supabaseKey = if ($pub) { $pub.Trim() } elseif ($anon) { $anon.Trim() } else { '' }
}

if ([string]::IsNullOrWhiteSpace($supabaseKey)) {
  throw 'SUPABASE_ANON_KEY is empty.'
}

if (-not $SkipClean) {
  flutter clean
  flutter pub get
}

$baseDefines = @(
  '--dart-define=APP_ENV=production',
  "--dart-define=SUPABASE_URL=$supabaseUrl",
  "--dart-define=SUPABASE_ANON_KEY=$supabaseKey"
)

# 1. Production APK & AAB
$prodDefines = $baseDefines + '--dart-define=BUILD_VARIANT=production'
Write-Host "Building production APK & AAB (com.flatmaates.flatmaates, SUPABASE_URL=$supabaseUrl)..."
flutter build apk --release --flavor production @prodDefines
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Copy-Item 'build\app\outputs\flutter-apk\app-production-release.apk' 'build\app\outputs\flutter-apk\FlatMaates-production.apk' -Force

flutter build appbundle --release --flavor production @prodDefines
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Copy-Item 'build\app\outputs\bundle\productionRelease\app-production-release.aab' 'build\app\outputs\bundle\productionRelease\FlatMaates-production.aab' -Force

# 2. Testing APK (Gradle flavor 'qa' -> com.flatmaates.flatmaates.test, BUILD_VARIANT=testing)
$testDefines = $baseDefines + '--dart-define=BUILD_VARIANT=testing'
Write-Host "Building testing APK (com.flatmaates.flatmaates.test, SUPABASE_URL=$supabaseUrl)..."
flutter build apk --release --flavor qa @testDefines
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Copy-Item 'build\app\outputs\flutter-apk\app-qa-release.apk' 'build\app\outputs\flutter-apk\FlatMaates-testing.apk' -Force

Write-Host "Dual build complete:"
Write-Host " - build\app\outputs\flutter-apk\FlatMaates-production.apk"
Write-Host " - build\app\outputs\bundle\productionRelease\FlatMaates-production.aab"
Write-Host " - build\app\outputs\flutter-apk\FlatMaates-testing.apk"
