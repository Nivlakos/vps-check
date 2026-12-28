[CmdletBinding()]
param(
    [string] $Destination = 'E:\UserData\Downloads',
    [string] $RuIdentityFile,
    [string] $FirstByteIdentityFile,
    [string] $RuUser = 'root',
    [string] $FirstByteUser = 'root'
)
$ErrorActionPreference = 'Stop'
$scp = (Get-Command scp.exe -ErrorAction Stop).Source
New-Item -ItemType Directory -Force -Path $Destination | Out-Null
$staging = Join-Path $Destination ('.wg-download-' + [Guid]::NewGuid().ToString('N'))
$sid = '*' + [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
function Set-PrivateAcl([string] $Path, [switch] $Directory) {
    $right = if ($Directory) { ':(OI)(CI)F' } else { ':F' }
    & icacls.exe $Path /inheritance:r /grant:r ($sid + $right) | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Cannot restrict Windows ACL for $Path." }
}
New-Item -ItemType Directory -Path $staging | Out-Null
try {
    Set-PrivateAcl $staging -Directory
    $pins = Join-Path $staging 'known_hosts'
    @'
194.87.239.48 ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCXIXJDRATd63ytZ985GlJrLlDE4UBk3LF4TjKs0jz8bWGxOTZHvDiLpN4+/9tzULu4CQbLmUm48qy33+EkkHXKhRyiR1BWd31Oj1oh9VUIoAIDE2/CjjggDPP9Tu+uCamo2jQkwCglsCT7OWILwDVbNC3TzAFRGMHYxQggJ6NXvWTYO7SRFgZM8lAd9DQjzmiGRaCm8zTa0q3FPwRl0ndTg783G9ZsZChHtx/Xuz4tTW9EIJKks9Rb1vRp2Q0P2liaWcTVtbf//kI7aJaWyMzrl6tDzNumUlP2gpQ3hRRFioROQ2GbFUdk9wnFJCGiUVpCk6Qc+cen6m/2RbREe6+toW9Knh88EGdDqbploqk1ARCoVE6GJ3meBPz7JNuXcmY2VgMpwUAHL50w+s7nT7YhyZycni0L93v/C9z6G9ym8XFQA+7h/IRBt1S3nCJPEuDSsvHvtx51da1LVpmDg9eXsoYI7725YX+upVFlcar4gP9Q/zGxOJMtQnp+eV2WyX8=
194.87.239.48 ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBELjmHTXmd542NfAmNA9zU1I//yl+mbF3GOIFLTv/ZSY6I3iYb5wk21DjlB2EJCiu7xk3S3NF4zhKEISFENogXw=
194.87.239.48 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILIgAxq2pLCooRQSYbULCHmPjFtzctUDSzf7RqlppbLV
91.217.81.63 ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCbj9nH5xyG0gKhS84j40gwHuIyuvZaeT6n3dJtSyZ1Tc3wKZzyfgETX9ApRss4cGGeuTVa6kxbnFeLbtG/yTaCEPI6X5jFiMBqx+ZOj0GZtn4CKR44N+hJLLp5k7OOwJb+NCYbEyz4EBYxEj7MuWGS0wOE5Ktwwq+FmDqVeCIKKI2WmBT/kFgOPA1er6MRbd4qB54cy7WIW7jLOR9MCbAEZ1hLsh0oJk9VupmYzFH4Yqzj6+57Wc/0oWugSu/iUM6fV40IMPY+gB73gsbLJyNoJSzIAar12QnYrJSdVoQtg7xxf9Uz0Vf/nkLncNnnvekp8omKkY56k3dXXhDqjwvck/RNBYzVBiz30If6NWUL8zyYk6XAMTswGkZ+IFecIAumBzICdGcTZ8L61TWwku8NKAxLsJtxIs1l90sx4w4MftqxEiDq5lX1GHxN0YeLw6vUXZq2o0fYSsw0eO3ao3dVYSkuUK68qs7kvbbVLk/TksvtLPcSapA8aqSZ83ymmCs=
91.217.81.63 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBdD60+5ft+phvQbpIwX6rxnlpfVCrL+blFe5nZlH4E6
'@ | Set-Content -LiteralPath $pins -Encoding ASCII

    $hosts = @(
        @{ Ip = '194.87.239.48'; User = $RuUser; Identity = $RuIdentityFile; Name = 'client02.conf'; Remote = '/root/ruvds-clients-01-50/client02.conf' }
        @{ Ip = '91.217.81.63'; User = $FirstByteUser; Identity = $FirstByteIdentityFile; Name = 'WG-client19.conf'; Remote = '/etc/firstbyte-cascade/clients/wg/WG-client19/WG-client19.conf' }
    )
    foreach ($server in $hosts) {
        $dst = Join-Path $Destination $server.Name
        if (Test-Path -LiteralPath $dst) { throw "Refusing to overwrite $dst." }
    }
    foreach ($server in $hosts) {
        $tempFile = Join-Path $staging $server.Name
        $options = @('-o','StrictHostKeyChecking=yes','-o',('UserKnownHostsFile="' + $pins + '"'),'-o','GlobalKnownHostsFile=NUL','-o','UpdateHostKeys=no')
        if ($server.Identity) { $options += @('-i', $server.Identity) }
        $from = '{0}@{1}:{2}' -f $server.User, $server.Ip, $server.Remote
        & $scp @options $from $tempFile
        if ($LASTEXITCODE -ne 0) { throw "SCP failed for $($server.Ip). No host-key bypass is enabled." }
        Set-PrivateAcl $tempFile
    }
    foreach ($server in $hosts) {
        $dst = Join-Path $Destination $server.Name
        Move-Item -LiteralPath (Join-Path $staging $server.Name) -Destination $dst
        Set-PrivateAcl $dst
        Write-Host "Saved: $dst"
    }
} finally {
    Remove-Item -LiteralPath $staging -Force -Recurse -ErrorAction SilentlyContinue
}
