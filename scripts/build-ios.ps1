param(
    [string]$Owner = "cruwiel",
    [string]$Repo = "doner-usta",
    [string]$Branch = "main",
    [string]$Workflow = "ios-ipa.yml"
)

$ErrorActionPreference = "Stop"

$token = $env:GITHUB_TOKEN_DONER
if ([string]::IsNullOrWhiteSpace($token)) {
    $secure = Read-Host -Prompt "GITHUB_TOKEN_DONER gir (ekranda gizlenir)" -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        $token = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    }
}

$headers = @{
    Authorization          = "Bearer $token"
    Accept                 = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

$repoUrl = "https://api.github.com/repos/$Owner/$Repo"
$dispatchUrl = "$repoUrl/actions/workflows/$Workflow/dispatches"

function Set-RepoPrivate([bool]$isPrivate) {
    $body = (@{ private = $isPrivate } | ConvertTo-Json -Compress)
    Invoke-RestMethod -Method Patch -Uri $repoUrl -Headers $headers -Body $body | Out-Null
}

Write-Host "1/2 Repo gecici olarak public yapiliyor..."
Set-RepoPrivate -isPrivate $false

try {
    Write-Host "2/2 Workflow tetikleniyor ($Workflow)..."
    $dispatchBody = (@{ ref = $Branch } | ConvertTo-Json -Compress)
    Invoke-RestMethod -Method Post -Uri $dispatchUrl -Headers $headers -Body $dispatchBody | Out-Null
    Write-Host "Build baslatildi. Bitince workflow repo'yu otomatik private yapacak."
    Write-Host "Actions sayfasi: https://github.com/$Owner/$Repo/actions"
} catch {
    Write-Warning "Workflow tetiklenemedi, repo guvenlik icin tekrar private yapiliyor..."
    try {
        Set-RepoPrivate -isPrivate $true
    } catch {
        Write-Error "KRITIK: Repo geri private yapilamadi! GitHub'dan manuel private yap."
    }
    throw
}
