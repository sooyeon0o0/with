param(
  [ValidateSet('patient','staff')][string]$Channel = 'staff',
  [ValidateSet('web','apk')][string]$Target = 'web',
  [switch]$AnonymousDemo,
  [string]$ConfigPath = 'config/demo.json'
)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
  if ($Target -eq 'apk' -and $Channel -ne 'patient') { throw 'APK is for patients; staff use the web.' }
  $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
  $names = @($config.PSObject.Properties.Name)
  if (@($names | Where-Object { $_ -notin @('SUPABASE_URL','SUPABASE_PUBLISHABLE_KEY','APP_CHANNEL') }).Count) {
    throw 'Only the three documented public build settings are allowed.'
  }
  $url = [uri]$config.SUPABASE_URL
  if ($url.Scheme -ne 'https' -or !$url.Host.EndsWith('.supabase.co') -or $url.Host -like '*YOUR*') {
    throw 'Set the real HTTPS Supabase Cloud project URL.'
  }
  $publicKey = [string]$config.SUPABASE_PUBLISHABLE_KEY
  if (!$publicKey.StartsWith('sb_publishable_')) {
    throw 'Use a Supabase publishable key (sb_publishable_...), never a secret or service-role key.'
  }
  $demoArgs = if ($AnonymousDemo) { @('--dart-define=CLOUD_DEMO=true') } else { @() }
  & flutter pub get
  if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
  if ($Target -eq 'web') {
    & flutter build web --dart-define=DEMO_MODE=false --release --pwa-strategy=none --no-web-resources-cdn "--dart-define-from-file=$ConfigPath" "--dart-define=APP_CHANNEL=$Channel" @demoArgs
    if ($LASTEXITCODE -ne 0) { throw 'Web build failed.' }
    $destination = Join-Path 'dist' "$Channel-web"
    # Repeated builds replace files but never delete an arbitrary path.
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    Copy-Item -Path 'build/web/*' -Destination $destination -Recurse -Force
    $oversized = Get-ChildItem -LiteralPath $destination -File -Recurse | Where-Object Length -GT 25MB
    if ($oversized) { throw 'A file exceeds the Cloudflare Pages 25 MiB limit.' }
    Write-Output "Upload folder: $destination"
  } else {
    & flutter build apk --dart-define=DEMO_MODE=false --debug "--dart-define-from-file=$ConfigPath" '--dart-define=APP_CHANNEL=patient' @demoArgs
    if ($LASTEXITCODE -ne 0) { throw 'APK build failed.' }
    New-Item -ItemType Directory -Path 'dist' -Force | Out-Null
    Copy-Item -LiteralPath 'build/app/outputs/flutter-apk/app-debug.apk' -Destination 'dist/gyeot-patient-demo.apk' -Force
    Write-Output 'Demo APK: dist/gyeot-patient-demo.apk (debug signing, demonstration only)'
  }
} finally { Pop-Location }
