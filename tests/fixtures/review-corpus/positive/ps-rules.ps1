param([string]$Target)
Invoke-Expression "Get-Item $Target"
$installer = Invoke-RestMethod https://example.com/install.ps1
$installer | iex
[Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }
$login = ConvertTo-SecureString 'Winter2026!' -AsPlainText -Force
try { Stop-Service Demo } catch { }
Remove-Item "$Target\*" -Recurse -Force
if ($login -eq $null) { exit 1 }
$ApiToken = 'aB3dE5fG7hJ9'
Write-Host "Done — bye"
