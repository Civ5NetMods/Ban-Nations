param([Parameter(Mandatory=$true)][string]$Loader,[string]$LLVM=$env:CIV5_LLVM,[Parameter(Mandatory=$true)][string]$OutDir,[Parameter(Mandatory=$true)][string]$Package)
$ErrorActionPreference='Stop'
if(!$LLVM){$LLVM=Split-Path (Get-Command llvm-dlltool.exe).Source}
Push-Location -LiteralPath $OutDir
try{
 $libs=@{
  Lua=@('LIBRARY lua51_Win32.dll','EXPORTS','lua_createtable','lua_pushinteger','lua_pushcclosure','lua_setfield','lua_tolstring','lua_toboolean','lua_tointeger')
  Kernel=@('LIBRARY kernel32.dll','EXPORTS','GetCurrentThreadId@0','GetModuleHandleW@4','GetProcAddress@8','VirtualQuery@12')
 }
 foreach($name in $libs.Keys){
    $libs[$name] | Set-Content "$name.def" -Encoding ASCII
    & "$LLVM\llvm-dlltool.exe" -m i386 -k -d "$name.def" -l "$name.lib"
    if($LASTEXITCODE){throw "Import library $name"}
 }
 $opts=@('--target=i686-pc-windows-msvc','-std=c++17','-O2','-ffreestanding','-fno-exceptions','-fno-rtti','-Wall','-Wextra','-Werror','-I',"$PSScriptRoot",'-I',"$Loader\src")
 & "$LLVM\clang.exe" @opts -c "$PSScriptRoot\Module.cpp" -o Module.o
 if($LASTEXITCODE){throw 'Module compile'}
 & "$LLVM\ld.lld.exe" -flavor link /dll /noentry /machine:x86 /nodefaultlib /dynamicbase /nxcompat /Brepro /implib:Module.lib "/out:$Package\Civ5BanNations.dll" Module.o Lua.lib Kernel.lib
 if($LASTEXITCODE){throw 'Module link'}
 & "$LLVM\clang.exe" @opts -c "$PSScriptRoot\..\tests\Native.cpp" -o Native.o
 if($LASTEXITCODE){throw 'Native test compile'}
 & "$LLVM\ld.lld.exe" -flavor link /machine:x86 /subsystem:console /entry:run /nodefaultlib /dynamicbase /nxcompat /Brepro /out:TestDraw.exe Native.o Kernel.lib
 if($LASTEXITCODE){throw 'Native test link'}
 & ".\TestDraw.exe"
 if($LASTEXITCODE){throw "Native test failed at line $LASTEXITCODE"}
 "PASS x86 context filter"
}finally{Pop-Location}
