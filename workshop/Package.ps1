# Package the verified release files for Steam without contacting Steam or changing the catalog.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$folder='Ban Nations (v 1)'
$inputDir="$root\out\official"
$zip="$inputDir\BanNations.zip"
$hash=(Get-FileHash -LiteralPath $zip).Hash
if([IO.File]::ReadAllText("$zip.sha256").Trim() -cne "$hash  BanNations.zip"){throw 'ZIP hash mismatch'}
$files=@('C5ML.module','Civ5BanNations.dll','C5MLBanNationsLobby.lua','C5MLBanNationsLobby.xml','BanNations.modinfo')
$contents=@(tar.exe -tf $zip)
if($LASTEXITCODE -or (Compare-Object @($files|ForEach-Object {"$folder/$_"}) $contents)){throw 'Invalid ZIP layout'}
$stage=Join-Path "$root\out\workshop" ([guid]::NewGuid().ToString('N'))
$check="$stage\unpacked"
[void][IO.Directory]::CreateDirectory($check)
tar.exe -xf $zip -C $stage
if($LASTEXITCODE){throw 'ZIP extraction failed'}
$source="$stage\$folder"
foreach($file in $files){
 if((Get-FileHash -LiteralPath "$source\$file").Hash -ne (Get-FileHash -LiteralPath "$inputDir\package\$folder\$file").Hash){throw "Different release file $file"}
}
$info=([xml][IO.File]::ReadAllText("$source\BanNations.modinfo")).Mod
if($info.version -cne '1' -or $info.Properties.Name -cne 'Ban Nations' -or $info.Properties.Civ5NetMods -ne '1'){throw 'Workshop v1 metadata required'}
if(Compare-Object @('C5ML.module','Civ5BanNations.dll','C5MLBanNationsLobby.lua','C5MLBanNationsLobby.xml') @($info.Files.File | ForEach-Object {$_.InnerText})){throw 'File list mismatch'}
foreach($entry in $info.Files.File){
 if($entry.md5 -ne (Get-FileHash -LiteralPath "$source\$($entry.InnerText)" -Algorithm MD5).Hash){throw 'Invalid modinfo checksum'}
}
$mod="$stage\Ban Nations.civ5mod"
tar.exe -cf $mod --format=7zip -C $source @files
if($LASTEXITCODE){throw 'Workshop packaging failed'}
tar.exe -xf $mod -C $check
if($LASTEXITCODE -or (Compare-Object $files @((Get-ChildItem -LiteralPath $check -Force).Name))){throw 'Invalid Workshop layout'}
foreach($file in $files){
 if((Get-FileHash -LiteralPath "$source\$file").Hash -ne (Get-FileHash -LiteralPath "$check\$file").Hash){throw "Workshop mismatch $file"}
}
$description="$PSScriptRoot\Description.bbcode"
if((Get-Item -LiteralPath $description).Length -ge 8000){throw 'Description too long'}
$dest="$root\out\workshop"
Copy-Item -LiteralPath $mod,$description -Destination $dest -Force
"PASS Workshop v1, release $($info.Properties.ReleaseVersion), 5 files match the GitHub ZIP"
"$dest\Ban Nations.civ5mod"
