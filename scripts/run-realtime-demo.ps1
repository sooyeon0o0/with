param(
  [Parameter(Mandatory)][ValidateSet('web','app')][string]$Target,
  [switch]$AnonymousDemo,
  [string]$ConfigPath = 'config/demo.json',
  [string]$DeviceId = 'emulator-5554'
)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
  if (!(Test-Path -LiteralPath $ConfigPath)) {
    throw 'Create config/demo.json from demo.example.json and set the Supabase project URL and publishable key. No server connection is configured yet.'
  }
  $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
  if (@($config.PSObject.Properties.Name | Where-Object { $_ -notin @('SUPABASE_URL','SUPABASE_PUBLISHABLE_KEY','APP_CHANNEL') }).Count) {
    throw 'Only public Supabase URL, publishable key and channel settings are allowed. Do not include passwords or secret keys.'
  }
  $projectUrl = [uri]$config.SUPABASE_URL
  if ($projectUrl.Scheme -ne 'https' -or !$projectUrl.Host.EndsWith('.supabase.co') -or $projectUrl.Host -like '*YOUR*' -or !([string]$config.SUPABASE_PUBLISHABLE_KEY).StartsWith('sb_publishable_')) {
    throw 'Set a real Supabase Cloud URL and sb_publishable_ key. Never use a service-role or secret key.'
  }
  # Keep the existing local preview on 8341 separate from the real database run.
  $demoArgs = if ($AnonymousDemo) { @('--dart-define=CLOUD_DEMO=true') } else { @() }
  if ($Target -eq 'web') {
    & flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8342 --dart-define=DEMO_MODE=false --dart-define=APP_CHANNEL=staff "--dart-define-from-file=$ConfigPath" @demoArgs
  } else {
    & flutter run -d $DeviceId --dart-define=DEMO_MODE=false --dart-define=APP_CHANNEL=patient "--dart-define-from-file=$ConfigPath" @demoArgs
  }
  if ($LASTEXITCODE -ne 0) { throw 'Connected demo did not start. Check the device and configuration.' }
} finally { Pop-Location }
