<# Invoke-Expression, iex and -SkipCertificateCheck in a comment
   try { } catch { } #>
param([Parameter(Mandatory)][string]$Target, [string]$TokenName = 'API_TOKEN')
$ErrorActionPreference = 'Stop'
# iex (irm https://example.com/a.ps1)
$text = 'Invoke-Expression "x" -eq $null'
$login = ConvertTo-SecureString $env:DEPLOY_PASSWORD -AsPlainText -Force
try { Stop-Service Demo } catch { Write-Error $_; throw }
try { Remove-Item $Target } catch { <# already gone #> }
Remove-Item "$Target\*" -Recurse -Force
if ($null -eq $login) { exit 1 }
$ApiToken = $env:API_TOKEN
Get-Alias iex | Where-Object Definition -ne $null
Connect-Demo $ApiToken $TokenName $text
