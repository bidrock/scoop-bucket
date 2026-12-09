$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
if (Get-Command maskotto -ErrorAction SilentlyContinue) { throw 'Expected a clean runner.' }
# Use the official Scoop CLI with its normal package, bucket and shim directories.
git clone -q --depth 1 https://github.com/ScoopInstaller/Install "$env:RUNNER_TEMP/scoop-install"
& "$env:RUNNER_TEMP/scoop-install/install.ps1" -RunAsAdmin
$env:PATH="$home/scoop/shims;$env:PATH"
scoop bucket add bidrock https://github.com/bidrock/scoop-bucket
scoop install maskotto
if ((maskotto --version) -notmatch '^maskotto \d+\.\d+\.\d+$') { throw 'Package shim failed.' }
scoop update maskotto
$script=(Join-Path (scoop prefix maskotto) 'maskotto.ps1')
$testHome=Join-Path $env:RUNNER_TEMP (New-Guid).Guid; mkdir $testHome | Out-Null
# Isolate files; fake only network responses and human prompts for the profile/revert test.
& {
  Set-Variable HOME -Scope Local -Force -Value $testHome
  $token='sk-ant-oat-test-only-not-a-real-credential'; $key='mko_'+('1'*64)
  function Invoke-RestMethod { param($Uri,$Method,$Headers,$Body,$ContentType,$MaximumRedirection,$TimeoutSec)
    switch -Wildcard ($Uri) {
      '*/setup/ready' { return @{status='approved';desktopModels=@('claude-test-1')} }
      '*/setup/redeem' {return @{key=$key}}
      '*/setup/check' {return @{ok=$true}}
      '*/v1/models*' {return @{data=@(@{id='claude-test-1'})}}
      default {throw 'Unexpected request.'}
    }
  }
  function Read-Host {param($Prompt,[switch]$AsSecureString) ConvertTo-SecureString $token -AsPlainText -Force}
  & $script setup claude-desktop
  if ($LASTEXITCODE) {throw 'Desktop setup failed.'}
  $path="$testHome/.maskotto/claude-desktop-gateway.json"; $profile=Get-Content -Raw $path | ConvertFrom-Json
  if ($profile.inferenceGatewayApiKey -cne $token -or $profile.inferenceCustomHeaders.'X-Maskotto-Key' -cne $key -or $profile.inferenceModels[0] -cne 'claude-test-1') {throw 'Wrong generated profile.'}
  & $script setup claude-desktop; if ($LASTEXITCODE) {throw 'Repeat setup failed.'}
  & $script revert claude-desktop; if ($LASTEXITCODE -or (Test-Path $path)) {throw 'Revert failed.'}
}
scoop uninstall maskotto
if (Get-Command maskotto -ErrorAction SilentlyContinue) { throw 'Uninstall left a shim.' }
