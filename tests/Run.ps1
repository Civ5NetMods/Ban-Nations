param([string]$Loader,[string]$Game)
$ErrorActionPreference='Stop'
. "$Loader\tests\LuaVM.ps1" -Game $Game
$dir=Split-Path $PSScriptRoot
$xml=[xml][IO.File]::ReadAllText("$dir\src\C5MLBanNationsLobby.xml")
$ids=@($xml.SelectNodes('//*[@ID and not(ancestor::Instance)]')|ForEach-Object {$_.ID})
function Get-InstanceIds([string]$name){
    $nodes=$xml.SelectNodes("//Instance[@Name='$name']//*[@ID]")
    if(!$nodes.Count){throw "Missing instance $name"}
    ($nodes|ForEach-Object {$_.ID}) -join ','
}
if(!$xml.SelectSingleNode('//ScrollPanel[@Vertical="1"]/Stack[@ID="Cards"]')){throw 'Scroll panel layout'}
if(!$xml.SelectSingleNode('//CheckBox[@ID="ShowBanInfo" and @Hidden="1"]')){throw 'Chat control must start hidden'}
$open=$xml.SelectSingleNode('//*[@ID="Open"]')
$back=$xml.SelectSingleNode('//*[@ID="Back"]')
$add=$xml.SelectSingleNode('//*[@ID="Add"]')
if($open.Anchor -ne 'L,T' -or $open.Size -ne '156,28' -or $open.Offset -ne '775,10'){throw 'Lobby header placement'}
if(!$open.SelectSingleNode('./Label[@ID="OpenText" and @Offset="0,-2"]')){throw 'Caption placement'}
if(!$xml.SelectSingleNode('//Instance[@Name="ChoiceRow"]/Container[@Size="630,76"]') -or
   !$xml.SelectSingleNode('//Instance[@Name="NationChoice"]/Grid[@Size="312,76"]/Button[@ID="Pick" and @Size="312,76"]')){throw 'Choice grid size'}
if($back.Anchor -ne 'L,B' -or $add.Anchor -ne 'R,B' -or $back.Offset -ne '26,28' -or $add.Offset -ne $back.Offset -or $add.Size -ne $back.Size){throw 'Nation list footer placement'}
$lua=[IO.File]::ReadAllText("$PSScriptRoot\Test.lua")
$bridge=[IO.File]::ReadAllText("$Loader\src\Bridge.lua").Replace('@KEY@','__Civ5ModLoader_12b7b28e_4384_4337_bdca_855387c8b75e').Replace('@REGISTRY@','lab').Replace('@KIND@','Lobby')
$source=@('Room','Window')|ForEach-Object {[IO.File]::ReadAllText("$dir\src\$_.lua")}
$lua=$lua.Replace('@BRIDGE@',$bridge).Replace('@MODULE@',($source -join [char]10)).Replace('@IDS@',($ids -join ',')).Replace('@CARDS@',(Get-InstanceIds 'NationCard')).Replace('@ROW@',(Get-InstanceIds 'ChoiceRow')).Replace('@PICK@',(Get-InstanceIds 'NationChoice'))
$result=[PathVM]::Check($lua)
if($result -notlike 'PASS *'){throw $result}
$result
