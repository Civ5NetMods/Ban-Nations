param([Parameter(Mandatory)][string]$Loader,[Parameter(Mandatory)][string]$Game,[Parameter(Mandatory)][string]$Package)
$ErrorActionPreference='Stop'
. "$Loader\tests\LuaVM.ps1" -Game $Game
$layout=[xml][IO.File]::ReadAllText("$Package\C5MLBanNationsLobby.xml")
if($layout.Context.Name -cne 'C5MLBanNationsLobby'){throw 'Wrong lobby context'}
$code=@"
local base=[==[@BASE@]==]
assert(loadfile(base.."C5MLBanNationsLobby.lua"))
local open=assert(package.loadlib(base.."Civ5BanNations.dll","luaopen_Civ5BanNations"))
local api=assert(open())
assert(api.Supported()==0 and api.C5MLCanToggle()==1)
assert(api.BeginDraw("",true,22)==0)
local restored,passes,excluded,invalid,resets,poolErrors,slotErrors=api.EndDraw()
assert(restored==1 and passes==0 and excluded==0 and invalid==0 and resets==0 and poolErrors==0 and slotErrors==0)
return "PASS packaged Ban Nations lobby, x86 DLL exports and inactive draw"
"@
[PathVM]::Check($code.Replace('@BASE@',"$Package\"))
