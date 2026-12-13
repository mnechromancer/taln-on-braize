# Kept so tools\blendini\blendini.ps1 still works: the workshop itself lives in tools\gametools\blendini.
& (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "..\gametools\blendini\blendini.ps1") @args
exit $LASTEXITCODE
