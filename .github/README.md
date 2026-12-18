# wxGlade for Windows x64

[Download the latest Windows release](https://github.com/oodler577/wxGlade/releases/latest) · [Windows builds](https://github.com/oodler577/wxGlade/actions/workflows/windows.yml) · [Original wxGlade project](https://github.com/wxGlade/wxGlade)

This community fork packages the stable release of [wxGlade](https://github.com/wxGlade/wxGlade), a visual designer for wxWidgets. The application generates Perl, Python, C++, Lisp and XRC. All Windows packaging changes live under `.github/`. The application files and code generators are unchanged.

## Installation

Download **wxGlade-1.1.1-win64-setup.exe** from the [release assets](https://github.com/oodler577/wxGlade/releases/latest). Run the installer and open **wxGlade** from the Start menu. A desktop shortcut is optional. To update, run the new installer. To uninstall, use Windows Settings → Apps → Installed apps.

For a portable copy, extract **wxGlade-1.1.1-win64-portable.zip** and keep its files together. Run `wxgladew.exe` for the editor or use `wxglade.exe` from the application directory for console output. For example, run this in PowerShell to generate Perl from a project.

```powershell
.\wxglade.exe -g perl -o "C:\Projects\MyApp.pl" "C:\Projects\MyApp.wxg"
```

The installer and portable build include Python 3.10.11 x64, wxPython 4.2.1 and pywin32 306. They require no separate Python installation. The [Perl Guilds guide](https://wiki.perl-guilds.net/index.php?title=Developing_and_Distributing_wxPerl_Applications_on_Windows) covers running generated programs with wxPerl. The bundled Python 3.10 series has reached end of life. Open trusted projects and check the release notes for packaging limitations.

See the [upstream README](../README.rst), [user manual](https://wxglade.sourceforge.net/docs/), [credits](../CREDITS.txt) and [license](../LICENSE.txt). For Windows packaging details, see [the build instructions](windows/README.md).
