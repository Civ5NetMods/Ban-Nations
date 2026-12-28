param(
    [string]$Loader,
    [string]$Game="C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization V",
    [Alias('OfficialLoader')][switch]$Release
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
if(!$Loader){
    $parent=Split-Path $root
    $Loader=Join-Path $parent 'Net-Mod-Loader'
    if(!(Test-Path -LiteralPath $Loader)){$Loader=Join-Path $parent 'civ5-mod-loader'}
}
$Loader=(Resolve-Path -LiteralPath $Loader).Path
$Game=(Resolve-Path -LiteralPath $Game).Path
if(!(Test-Path -LiteralPath "$Loader\src\C5MLCompatibility.h")){throw 'Net Mod Loader 0.9.12 or later required'}
$utf=[text.utf8encoding]::new($false)
$source=@('Room','Window') | ForEach-Object {[IO.File]::ReadAllText("$PSScriptRoot\$_.lua")}
$combined=($source -join "`n")
$ps32="$env:WINDIR\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
& $ps32 -NoProfile -ExecutionPolicy RemoteSigned -File "$root\tests\Run.ps1" -Loader $Loader -Game $Game
if($LASTEXITCODE){throw 'Lobby tests failed'}
. "$Loader\src\Sign.ps1"
$flavor=if($Release){'official'}else{'lab'}
$out=Join-Path $root "out\$flavor"
$package="$out\package\Ban Nations (v 1)"
[void][IO.Directory]::CreateDirectory($package)
$meta=[xml][IO.File]::ReadAllText("$PSScriptRoot\BanNations.modinfo")
$version=[int]$meta.Mod.Properties.ModuleVersion
$tag=$meta.Mod.Properties.ReleaseVersion
if($meta.Mod.version -cne '1' -or $meta.Mod.Properties.Name -cne 'Ban Nations' -or
   $meta.Mod.Properties.Civ5NetMods -ne '1' -or $version -lt 1 -or $tag -cnotmatch '^\d+\.\d+\.\d+$'){throw 'Metadata'}
$assets=@('C5MLBanNationsLobby.lua','C5MLBanNationsLobby.xml')
$files=$assets+@('Civ5BanNations.dll','C5ML.module','BanNations.modinfo')
foreach($existing in Get-ChildItem -LiteralPath $package -Force){
    if($existing.Name -cnotin $files -or ($existing.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Unexpected file'}
}
[IO.File]::WriteAllText("$package\$($assets[0])",$combined,$utf)
Copy-Item -LiteralPath "$PSScriptRoot\$($assets[1])" -Destination $package -Force
& "$PSScriptRoot\Compile.ps1" -Loader $Loader -OutDir $out -Package $package
Write-ModuleRecord -Path $package -Id BanNations -Name 'Ban Nations' -Version $version -Managed -Release:$Release
if(Compare-Object -CaseSensitive ($files[0..3]) @($meta.Mod.Files.File | ForEach-Object {$_.InnerText})){throw 'Invalid mod file list'}
foreach($file in $meta.Mod.Files.File){
    if($file.InnerText -cnotin $files){throw 'Unexpected metadata'}
    $file.SetAttribute('md5',(Get-FileHash -LiteralPath "$package\$($file.InnerText)" -Algorithm MD5).Hash)
}
Add-ModuleIcon -Metadata $meta -Path $package -Source "$PSScriptRoot\Icon.dds" -Release:$Release
[IO.File]::WriteAllText("$package\BanNations.modinfo",$meta.OuterXml,$utf)
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
$staging=Join-Path $out ('build-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($staging)
$zip=Join-Path $staging 'BanNations.zip'
$archive=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try{
    foreach($name in $files){
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,"$package\$name","Ban Nations (v 1)/$name")
    }
}finally{$archive.Dispose()}
if($Release){
    Add-Type -Path "$Loader\installer\ModulePackage.cs","$Loader\installer\WorkshopUpdate.cs","$Loader\installer\VersionCatalog.cs" -ReferencedAssemblies System.dll,System.Core.dll,System.Xml.dll,System.IO.Compression.dll,System.Web.Extensions.dll
    $v=[ModulePackage]::ValidateArchive('BanNations',[IO.File]::ReadAllBytes($zip),(Get-ReleaseChannel).modulePublicKey)
    if($v -ne $version){throw 'Official module verification failed'}
    if([ModulePackage]::Repository('Civ5NetMods/Net-Mod-Loader','BanNations') -cne 'Civ5NetMods/Ban-Nations'){throw 'Repository mismatch'}
}else{
    & "$Loader\installer\StageModule.ps1" -Id BanNations -Archive $zip -AboutFile "$PSScriptRoot\About.json" -ReleaseVersion $tag
}
& $ps32 -NoProfile -ExecutionPolicy RemoteSigned -File "$root\tests\Package.ps1" -Loader $Loader -Game $Game -Package $package
if($LASTEXITCODE){throw 'Module load failed'}
$target="$out\BanNations.zip"
[IO.File]::Copy($zip,$target,$true)
$hash=(Get-FileHash -LiteralPath $target).Hash
[IO.File]::WriteAllText("$target.sha256","$hash  BanNations.zip"+[char]10,$utf)
"PASS $flavor Ban Nations v$tag $hash"
$target
