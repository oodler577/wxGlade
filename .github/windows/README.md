# Maintaining the Windows packages

The [Windows workflow](../workflows/windows.yml) runs on pushes to `windows-installer`, manual dispatches and release tags. Release tags follow `v<upstream version>-win.<packaging revision>`. Only matching tag pushes in the packaging fork can publish a release. Test jobs have read-only access.

## Build inputs

- [release.json](release.json) pins the upstream commit, embedded Python archive, SourceForge binary and a [Perl Guilds sample project](https://github.com/The-Perl-Cottage-Guild/wxPerl-wxGlade-Templates/tree/54ba75f4c1549fe87458ca47905bf243aa166fa1/help-gui). Downloads are checked against SHA-256 hashes.
- The compatibility job exports the release with Git, installs only the locked Windows wheels in [requirements.txt](requirements.txt) and runs the original [launcher generator](../../install/make_exe.py). It puts the upstream icon into both launcher templates before the generator appends its executable ZIP. The build copy of pip stays outside the shipped directory.
- The comparison job on the branch takes the complete upstream Windows ZIP from SourceForge. It never edits the archive's contents. Both jobs use [the same Inno Setup script](wxGlade.iss).
- The unmodified SourceForge ZIP produced [five CLI access violations during shutdown](https://github.com/oodler577/wxGlade/actions/runs/50259803315/job/155015347360) and [the same error on GUI shutdown](https://github.com/oodler577/wxGlade/actions/runs/50260228799/job/155016780741). The comparison reports these separately and checks that the same operations have identical outcomes before and after installation. It verifies the generated output and that the editor opens and responds to a normal close request. A matching access violation in the original and installed versions is reported as a warning in the comparison, even when file contents agree. That installer is excluded from the release workflow. The release build rejects every nonzero launcher exit.
- Windows tests run the editor, inspect the project window, generate Perl, C++ and Python, compile the Python output, and regenerate Perl after inserting a method outside the generated blocks. The launchers use a PATH containing only Windows system directories. The installer tests verify shortcut targets, reinstallation, all installed file hashes and preservation of a sample user project during uninstall.

## Updating the release

The [weekly check](../workflows/check-upstream.yml) compares this package with the latest stable upstream release. Review a new source tag and binary distribution before changing the pins.

1. Fetch the stable tag from [upstream](https://github.com/wxGlade/wxGlade) and merge that tag into `windows-installer`. Keep all fork changes under `.github/`. The build fails if the application tree differs from the pinned commit.
2. Refresh the expected archive digests, version checks, dependency locks, download names and release notes. Verify that the two launcher names and the embedded runtime layout still match.
3. Push the branch and inspect the Windows jobs. A manual workflow dispatch also builds without publishing.
4. After the checks pass, create an annotated release tag on that commit and push only that tag. Increment the packaging revision for each new build of the same application version. The tag workflow rebuilds, tests, checksums and publishes the Python 3.10.11 installer and portable ZIP together as a full GitHub release.

Use a disposable Windows runner for installation tests. They exercise per-user installation, shortcuts, application startup and removal. wxGlade itself may register the current user's .wxg association.
