# Build and test Ban Nations

Use 64-bit Windows PowerShell 5.1, .NET Framework 4.8, Node.js and LLVM with clang, llvm-dlltool and ld.lld for Windows x86. Set `CIV5_LLVM` to the LLVM bin directory. Use a Steam installation of Civilization V with Brave New World and a checkout of [Net Mod Loader](https://github.com/Civ5NetMods/Net-Mod-Loader) v0.9.12 or later.

From the repository root, adjust the paths if needed and run the following commands.

~~~powershell
$game = (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 8930').InstallLocation
$loader = (Resolve-Path '..\Net-Mod-Loader').Path
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\src\Build.ps1 -Game $game -Loader $loader
node .\tests\Layout.cjs $game $loader
~~~

The build runs the lobby and chat tests, compiles the x86 DLL, tests the draw filter and checks the packaged lobby and DLL in an isolated Lua host. The layout tests read local executable and GameCore files as data. These tests do not launch the game.

Development builds produce `out/lab/BanNations.zip`. Use a development loader built with the same test key. The settings database retains the original `Civ5NationRules` identifier for existing local profiles.

## Release

Maintainers with the Civ5NetMods signing key can append `-Release` to the PowerShell build command. The build verifies the archive with the loader and writes `out/official/BanNations.zip` and `BanNations.zip.sha256`. It leaves the live catalog unchanged.

Keep the outer Workshop version at 1. Increment `ModuleVersion` for updates and set `ReleaseVersion` to the GitHub version without the leading v. Use the tag `vX.Y.Z` and attach the verified **BanNations.zip** to the release. Use **BanNations** as the product ID and `src/About.json` for catalog text. Follow the [loader release procedure](https://github.com/Civ5NetMods/Net-Mod-Loader/blob/main/docs/UPDATES.ru.md) to sign the catalog entry. Publish the catalog only after the GitHub download matches its recorded SHA-256. Include the Steam item ID once the Workshop listing exists.
