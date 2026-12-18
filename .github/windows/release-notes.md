## wxGlade 1.1.1 for Windows x64

For the [Perl Guilds Windows setup](https://wiki.perl-guilds.net/index.php?title=Developing_and_Distributing_wxPerl_Applications_on_Windows), download **wxGlade-1.1.1-win64-setup.exe**. It installs for the current user, adds a Start menu shortcut and offers a desktop shortcut. No separate Python installation is required.

| Download | Contents |
| --- | --- |
| `wxGlade-1.1.1-win64-setup.exe` | The unmodified [wxGlade v1.1.1 source](https://github.com/wxGlade/wxGlade/tree/v1.1.1) packaged with CPython 3.10.11 x64 |
| `wxGlade-1.1.1-win64-portable.zip` | The same build in a ZIP. Extract the entire folder and run `wxgladew.exe`. |
| `SHA256SUMS.txt` | Checksums for both downloads |

Both packages include wxPython 4.2.1 and pywin32 306. Use `wxgladew.exe` for the graphical editor or `wxglade.exe` for command-line generation. A separate language runtime is needed to run generated programs.

These are unsigned community packages. Windows may display a publisher warning. The runtime is pinned for compatibility. [Python 3.10 has reached end of life](https://devguide.python.org/versions/). Use trusted projects. As in upstream wxGlade, opening the editor can register the .wxg file association for the current user.

Run the installer again to update an existing installation. Remove it through Windows Settings under Installed apps.

### SourceForge comparison

The [original Windows ZIP](https://sourceforge.net/projects/wxglade/files/wxglade/1.1.1/) bundles Python 3.12.0. In [Windows tests](https://github.com/oodler577/wxGlade/actions/runs/50259803315/job/155015347360), its console launcher reported an access violation on exit after printing the version and generating files. The [GUI launcher also returned an access violation on exit](https://github.com/oodler577/wxGlade/actions/runs/50260228799/job/155016780741). The original ZIP remains a CI comparison only. This release uses Python 3.10.11 for both downloads.

Thanks to the wxGlade maintainers and contributors. The original application license and credits are included. [Packaging source and checks](https://github.com/oodler577/wxGlade/tree/windows-installer/.github/windows).
