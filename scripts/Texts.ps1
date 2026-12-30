# The texts of the windows, in the language of Windows when it is there.
function Get-WindowText([string]$Language = (Get-UICulture).Name) {
    $all = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'setup-texts.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
    $codes = @($all.PSObject.Properties.Name)
    $code = $codes | Where-Object { $_ -eq $Language } | Select-Object -First 1
    if (-not $code) { $code = $codes | Where-Object { $_.Split('-')[0] -eq $Language.Split('-')[0] } | Select-Object -First 1 }
    if (-not $code) { $code = 'en' }
    $all.$code
}
