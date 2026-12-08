$ErrorActionPreference = 'Stop'

$version = '1.0.4370.26'
$sha256 = '1C0DACAC84B70109B3FD42F90C53A0BA942ABC3A87590D7A4E0CCD86E4A06CF4'
$thirdParty = Join-Path (Split-Path $PSScriptRoot -Parent) 'third_party'
$sdk = Join-Path $thirdParty 'webview2'
$header = Join-Path $sdk 'build/native/include/WebView2.h'
$loader = Join-Path $sdk 'build/native/x64/WebView2LoaderStatic.lib'
$stamp = Join-Path $sdk ".verified-$version"
if ((Test-Path -LiteralPath $stamp) -and (Test-Path -LiteralPath $header) -and
    (Test-Path -LiteralPath $loader)) {
    "WebView2 SDK $version is ready."
    return
}

New-Item -ItemType Directory -Path $thirdParty -Force | Out-Null
$archive = Join-Path $thirdParty ("webview2-" + [guid]::NewGuid() + ".zip")
$uri = "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$version/microsoft.web.webview2.$version.nupkg"
try {
    Invoke-WebRequest -Uri $uri -OutFile $archive
    if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $sha256) {
        throw "The Microsoft WebView2 SDK $version archive did not match its pinned SHA-256."
    }
    Expand-Archive -LiteralPath $archive -DestinationPath $sdk -Force
    if (!(Test-Path -LiteralPath $header) -or !(Test-Path -LiteralPath $loader)) {
        throw "The extracted WebView2 SDK is missing the x64 build files."
    }
    Set-Content -LiteralPath $stamp -Value $sha256 -Encoding ascii
    "WebView2 SDK $version is ready."
} finally {
    if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
}
