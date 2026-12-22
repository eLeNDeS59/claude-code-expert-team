# Tests for guard.ps1: every case feeds a real tool-call JSON through stdin, the way Claude Code does.
#   pwsh -NoProfile -File ~/.claude/hooks/guard.tests.ps1 [-Guard <a candidate copy of guard.ps1>]
# Want: none (no decision) | deny.   Why: a word the deny reason must contain.   B = Bash tool, P = PowerShell tool.
# A = $true: the call comes from a sub-agent (it carries agent_id); without it the caller is the main session.
param([string]$Guard = (Join-Path $PSScriptRoot 'guard.ps1'))
$guard = (Resolve-Path -LiteralPath $Guard).ProviderPath
$lock = 'pwsh -NoProfile -File ~/.claude/tools/lock.ps1'
$B = 'Bash'; $P = 'PowerShell'
$proj = 'C:\Projects\App'      # a project that is not under the temp folder (it need not exist)
$cases = @(
    # ---- the build lock: a Gradle command that builds, lints, tests or installs goes through the lock tool's -Run ----
    @{ N = 'build without the lock';                   T = $B; Cwd = $proj; C = './gradlew :app:assembleDebug';                 Want = 'deny'; Why = 'without the shared build lock' }
    @{ N = 'unit tests without the lock';              T = $B; Cwd = $proj; C = 'cd /c/Projects/App && ./gradlew testDebugUnitTest --tests "*FooTest"'; Want = 'deny'; Why = 'lock tool in ONE step' }
    @{ N = 'lint without the lock, PowerShell';        T = $P; Cwd = $proj; C = '.\gradlew.bat :app:lintDebug';                 Want = 'deny'; Why = 'build guard' }
    @{ N = 'clean without the lock';                   T = $B; Cwd = $proj; C = './gradlew clean';                             Want = 'deny'; Why = 'build guard' }
    @{ N = 'a sub-agent without the lock';             T = $B; Cwd = $proj; A = $true; C = './gradlew :app:compileDebugKotlin'; Want = 'deny'; Why = 'build guard' }
    @{ N = 'a hand-made lock file does not count';     T = $B; Cwd = $proj; C = 'echo mine > "$S/App-build.lock"; ./gradlew :app:assembleDebug; rm "$S/App-build.lock"'; Want = 'deny'; Why = 'made by hand' }
    @{ N = 'home-coming: lock taken and released in the same command'; T = $B; Cwd = $proj; C = "T=`$($lock -Acquire -Folder C:/locks -Name App-build -Task 'copy home + compile' | sed -n 's/TOKEN=//p'); ./gradlew :app:compileDebugKotlin; $lock -Release -Folder C:/locks -Name App-build -Token `"`$T`""; Want = 'none' }
    @{ N = 'the lock tool only asked for its status';  T = $B; Cwd = $proj; C = "$lock -Status -Folder C:/locks; ./gradlew test"; Want = 'deny'; Why = 'build guard' }
    @{ N = 'build through the lock tool';              T = $B; Cwd = $proj; C = "$lock -Run -Folder C:/locks -Name App-build -Task 'unit tests' -TimeoutMinutes 15 -Shell bash -Command './gradlew :app:testDebugUnitTest'"; Want = 'none' }
    @{ N = 'build through the lock tool, PowerShell';  T = $P; Cwd = $proj; C = "$lock -Run -Folder C:\locks -Name App-build -Task 'lint' -Command '.\gradlew.bat :app:lintDebug'"; Want = 'none' }
    @{ N = 'device test through the lock, named device'; T = $B; Cwd = $proj; C = "$lock -Run -Folder C:/locks -Name App-build -Task 'device test' -Shell bash -Command 'ANDROID_SERIAL=emulator-5554 ./gradlew :app:connectedDebugAndroidTest'"; Want = 'none' }
    @{ N = 'the lock does not excuse an unnamed device'; T = $B; Cwd = $proj; C = "$lock -Run -Folder C:/locks -Name App-build -Task 'device test' -Shell bash -Command './gradlew :app:connectedDebugAndroidTest'"; Want = 'deny'; Why = 'every connected device' }
    @{ N = 'version only';                             T = $B; Cwd = $proj; C = './gradlew --version';                          Want = 'none' }
    @{ N = 'version into a file';                      T = $B; Cwd = $proj; C = './gradlew --version > v.txt 2>&1';             Want = 'none' }
    @{ N = 'task list';                                T = $B; Cwd = $proj; C = './gradlew tasks --all | head -40';             Want = 'none' }
    @{ N = 'dependency report';                        T = $P; Cwd = $proj; C = '.\gradlew.bat :app:dependencies --configuration releaseRuntimeClasspath'; Want = 'none' }
    @{ N = 'daemon status';                            T = $B; Cwd = $proj; C = './gradlew --status';                           Want = 'none' }
    @{ N = 'dry run';                                  T = $B; Cwd = $proj; C = './gradlew assembleDebug --dry-run';            Want = 'none' }
    @{ N = 'reading a gradle file in a project';       T = $B; Cwd = $proj; C = 'cat gradle.properties && ls gradle/ && grep -n kotlin build.gradle.kts'; Want = 'none' }
    @{ N = 'a throw-away project under temp is free';  T = $B; C = './gradlew assembleDebug';                                  Want = 'none' }
    @{ N = 'from the temp folder into a real project'; T = $B; C = 'cd /c/Projects/App && ./gradlew assembleDebug';            Want = 'deny'; Why = 'build guard' }
    @{ N = 'from the temp folder with -p';             T = $B; C = './gradlew -p C:/Projects/App assembleDebug';               Want = 'deny'; Why = 'build guard' }
    # the build tool's name as a FILE name is not a build (found by an independent review)
    @{ N = 'copying the wrapper files';                T = $B; Cwd = $proj; C = 'cp gradlew gradlew.bat /c/Projects/Copy/';      Want = 'none' }
    @{ N = 'copying the gradle folder';                T = $B; Cwd = $proj; C = 'cp -r app gradle /c/Projects/Copy/';            Want = 'none' }
    @{ N = 'listing the gradle folder and another';    T = $B; Cwd = $proj; C = 'ls gradle app';                                Want = 'none' }
    @{ N = 'listing the wrapper';                      T = $B; Cwd = $proj; C = 'ls -la gradlew settings.gradle.kts';           Want = 'none' }
    @{ N = 'reading the wrapper';                      T = $B; Cwd = $proj; C = 'cat gradlew README.md; head -5 gradlew settings.txt; wc -l gradlew README.md'; Want = 'none' }
    @{ N = 'comparing two wrappers';                   T = $B; Cwd = $proj; C = 'diff gradlew ../b/gradlew';                    Want = 'none' }
    @{ N = 'making folders';                           T = $B; Cwd = $proj; C = 'mkdir -p gradle app';                          Want = 'none' }
    @{ N = 'packing files';                            T = $B; Cwd = $proj; C = 'tar czf /tmp/x.tgz gradlew app';               Want = 'none' }
    @{ N = 'which gradle';                             T = $B; Cwd = $proj; C = 'which gradle java';                            Want = 'none' }
    @{ N = 'finding the wrapper';                      T = $B; Cwd = $proj; C = 'find . -name gradlew -not -path "./x/*"';      Want = 'none' }
    @{ N = 'testing that the wrapper exists';          T = $B; Cwd = $proj; C = '[ -f gradlew ] && echo ok; if [ -x ./gradlew ]; then echo yes; fi'; Want = 'none' }
    @{ N = 'PowerShell file commands';                 T = $P; Cwd = $proj; C = 'Copy-Item gradlew C:\x; Get-Content gradlew -TotalCount 5'; Want = 'none' }
    # which lock, and what it covers
    @{ N = 'a task claim is not the build lock';       T = $B; Cwd = $proj; C = "$lock -Acquire -Kind claim -Folder C:/l -Name task1 -Task t; ./gradlew test"; Want = 'deny'; Why = 'build guard' }
    @{ N = 'a device lock is not the build lock';      T = $B; Cwd = $proj; C = "$lock -Acquire -Folder C:/l -Name emulator-5554 -Task t; ANDROID_SERIAL=emulator-5554 ./gradlew connectedDebugAndroidTest"; Want = 'deny'; Why = 'build guard' }
    @{ N = 'a second build after the locked one';      T = $B; Cwd = $proj; C = "$lock -Run -Folder C:/l -Name App-build -Task t -Shell bash -Command './gradlew assembleDebug'; ./gradlew test"; Want = 'deny'; Why = 'build guard' }
    @{ N = 'the tool only named in a comment';         T = $B; Cwd = $proj; C = "# lock.ps1 -Run was busy, so run it directly`n./gradlew test"; Want = 'deny'; Why = 'build guard' }
    @{ N = '-Run under a lock that is not the build lock'; T = $B; Cwd = $proj; C = "$lock -Run -Folder C:/l -Name emulator-5554 -Task t -Shell bash -Command 'ANDROID_SERIAL=emulator-5554 ./gradlew connectedDebugAndroidTest'"; Want = 'deny'; Why = 'build guard' }
    @{ N = 'the tool held in a variable, bash';        T = $B; Cwd = $proj; C = "L='$lock'; `$L -Run -Folder C:/l -Name App-build -Task t -Shell bash -Command './gradlew :app:testDebugUnitTest'"; Want = 'none' }
    @{ N = 'the tool held in a variable, PowerShell';  T = $P; Cwd = $proj; C = "`$tool = `"`$HOME\.claude\tools\lock.ps1`"; & `$tool -Run -Folder C:\l -Name App-build -Task t -Command '.\gradlew.bat :app:lintDebug'"; Want = 'none' }
    @{ N = 'the tool by a Windows path without quotes, Bash'; T = $B; Cwd = $proj; C = 'pwsh -NoProfile -File C:\Users\me\.claude\tools\lock.ps1 -Run -Folder C:/l -Name App-build -Task t -Command ".\gradlew.bat :app:testDebugUnitTest --tests a.B" 2>&1 | tail -30'; Want = 'none' }
    @{ N = 'named device but no build lock';           T = $B; Cwd = $proj; C = 'ANDROID_SERIAL=emulator-5554 ./gradlew :app:connectedDebugAndroidTest'; Want = 'deny'; Why = 'build guard' }
    @{ N = 'PowerShell call operator without the lock'; T = $P; Cwd = $proj; C = '& .\gradlew.bat :app:assembleDebug';          Want = 'deny'; Why = 'build guard' }
    @{ N = 'behind timeout without the lock';          T = $B; Cwd = $proj; C = 'timeout 1500 ./gradlew.bat --console=plain :app:compileDebugKotlin > "$S/c.log" 2>&1'; Want = 'deny'; Why = 'build guard' }
    # report-only calls whose option values are not tasks
    @{ N = 'help with a property';                     T = $B; Cwd = $proj; C = './gradlew help -P foo=bar';                    Want = 'none' }
    @{ N = 'one property';                             T = $B; Cwd = $proj; C = './gradlew :app:properties --property version';  Want = 'none' }
    @{ N = 'variants of one kind';                     T = $B; Cwd = $proj; C = './gradlew :app:outgoingVariants --variant release'; Want = 'none' }
    @{ N = 'wrapper version';                          T = $B; Cwd = $proj; C = './gradlew wrapper --gradle-version 9.2.0 --distribution-type bin'; Want = 'none' }
    @{ N = 'source sets and Android dependencies';     T = $B; Cwd = $proj; C = './gradlew :app:sourceSets :app:androidDependencies'; Want = 'none' }
    @{ N = 'task list into a file, PowerShell';        T = $P; Cwd = $proj; C = '.\gradlew.bat tasks *> out.txt';              Want = 'none' }
    # ---- adb: a device command names its device ----
    @{ N = 'adb devices';                              T = $B; C = 'adb devices';                                              Want = 'none' }
    @{ N = 'adb version';                              T = $B; C = 'adb version';                                              Want = 'none' }
    @{ N = 'adb kill-server (not this guard''s rule)'; T = $B; C = 'adb kill-server';                                          Want = 'none' }
    @{ N = 'adb connect';                              T = $B; C = 'adb connect 127.0.0.1:5555';                               Want = 'none' }
    @{ N = 'adb install without a device';             T = $B; C = 'adb install app.apk';                                      Want = 'deny'; Why = 'names no device' }
    @{ N = 'adb install on a named emulator';          T = $B; C = 'adb -s emulator-5554 install -r app.apk';                  Want = 'none' }
    @{ N = 'adb shell without a device';               T = $B; C = 'adb shell pm list packages';                               Want = 'deny' }
    @{ N = 'adb logcat without a device';              T = $B; C = 'adb logcat -d';                                            Want = 'deny' }
    @{ N = 'adb wait-for-device without a device';     T = $B; C = 'adb wait-for-device';                                      Want = 'deny' }
    @{ N = 'adb -d (the USB phone) is not a name';     T = $B; C = 'adb -d install app.apk';                                   Want = 'deny' }
    @{ N = 'adb -e is not a name';                     T = $B; C = 'adb -e shell getprop';                                     Want = 'deny' }
    @{ N = 'adb -t names one transport';               T = $B; C = 'adb -t 3 shell getprop';                                   Want = 'none' }
    @{ N = 'ANDROID_SERIAL in front of adb';           T = $B; C = 'ANDROID_SERIAL=emulator-5554 adb install app.apk';         Want = 'none' }
    @{ N = 'local emulator by address';                T = $B; C = 'adb -s 127.0.0.1:5555 install x.apk';                      Want = 'none' }
    @{ N = 'install after cd';                         T = $B; C = 'cd app && adb install x.apk';                              Want = 'deny' }
    @{ N = 'second command unnamed';                   T = $B; C = 'adb -s emulator-5554 install x.apk; adb install y.apk';    Want = 'deny' }
    @{ N = 'named read with host pipe';                T = $B; C = 'adb -s emulator-5554 logcat -d 2>&1 | head -50';           Want = 'none' }
    @{ N = 'screenshot with host redirect';            T = $B; C = 'adb -s emulator-5554 exec-out screencap -p > shot.png';    Want = 'none' }
    @{ N = 'server start then named read';             T = $B; C = 'adb start-server && adb -s emulator-5554 shell getprop';   Want = 'none' }
    @{ N = 'named wait then shell';                    T = $B; C = 'adb -s emulator-5554 wait-for-device shell getprop sys.boot_completed'; Want = 'none' }
    @{ N = 'timeout wrapper, named';                   T = $B; C = 'timeout 600 adb -s emulator-5554 shell am instrument -w x'; Want = 'none' }
    # ---- the serial must be readable in the command itself ----
    @{ N = 'serial through a variable set here';       T = $B; C = 'SERIAL=emulator-5554; adb -s "$SERIAL" install x.apk';     Want = 'none' }
    @{ N = 'serial through ${VAR} set here';           T = $B; C = 'SERIAL=emulator-5554; adb -s ${SERIAL} install x.apk';     Want = 'none' }
    @{ N = 'serial in a variable nobody set';          T = $B; C = 'adb -s $SERIAL install x.apk';                             Want = 'deny'; Why = 'cannot read' }
    @{ N = 'serial computed from the device list';     T = $B; C = 'adb -s $(adb devices | awk ''NR==2{print $1}'') install x.apk'; Want = 'deny'; Why = 'cannot read' }
    @{ N = 'serial computed, quoted';                  T = $B; C = 'adb -s "$(cat serial.txt)" install x.apk';                 Want = 'deny' }
    @{ N = 'loop over literal serials';                T = $B; C = 'for s in emulator-5554 emulator-5556; do adb -s $s install x.apk; done'; Want = 'none' }
    @{ N = 'loop over a computed list';                T = $B; C = 'for s in $(adb devices | cut -f1); do adb -s $s install x.apk; done'; Want = 'deny' }
    # ---- text that only mentions the tools ----
    @{ N = 'echo with a quoted mention';               T = $B; C = 'echo "adb install is documented here"';                    Want = 'none' }
    @{ N = 'echo with a bare mention';                 T = $B; C = 'echo adb install x.apk';                                   Want = 'none' }
    @{ N = 'commit message';                           T = $B; C = 'git commit -m "fix adb install path"';                     Want = 'none' }
    @{ N = 'grep for a command';                       T = $B; C = 'grep -rn "adb shell" docs/';                               Want = 'none' }
    @{ N = 'pull request text';                        T = $B; C = 'gh pr create --title "adb" --body "run adb install app.apk to test"'; Want = 'none' }
    @{ N = 'which adb';                                T = $B; C = 'which adb';                                                Want = 'none' }
    @{ N = 'plain listing';                            T = $B; C = 'ls -la';                                                   Want = 'none' }
    @{ N = 'stopping adb by image name';               T = $B; C = 'taskkill /IM adb.exe /F';                                  Want = 'none' }
    @{ N = 'reading a gradle file';                    T = $B; C = 'cat gradle.properties && ls gradle/';                      Want = 'none' }
    @{ N = 'installing gradle itself';                 T = $B; C = 'brew install gradle';                                      Want = 'none' }
    @{ N = 'notes written through a here-document';    T = $B; C = "cat > docs/notes/x.md <<'EOF'`nadb install x.apk was denied`n./gradlew :app:installDebug (blocked)`nEOF"; Want = 'none' }
    @{ N = 'here-document fed to a shell';             T = $B; C = "bash <<'EOF'`nadb install x.apk`nEOF";                      Want = 'deny' }
    # ---- comments and quotes do not hide a command ----
    @{ N = 'apostrophe in a comment, then adb';        T = $B; C = "# don't touch the phone here`nadb install x.apk";           Want = 'deny' }
    @{ N = 'apostrophe in a comment, then gradle';     T = $B; C = "# it's the debug build`n./gradlew :app:installDebug";       Want = 'deny' }
    @{ N = 'escaped quotes around a command';          T = $B; C = 'echo \"; adb install x.apk; echo \"';                      Want = 'deny' }
    @{ N = 'a quote that never closes';                T = $B; C = "echo 'unterminated; adb install x.apk";                    Want = 'deny' }
    @{ N = 'Turkish text before the command';          T = $B; C = ('echo "' + [char]0x15F + [char]0x11F + [char]0x131 + [char]0x130 + [char]0xF6 + ' hazir"; adb install x.apk'); Want = 'deny' }
    # ---- ANDROID_SERIAL counts only where Gradle really sees it ----
    @{ N = 'gradle install to every device';           T = $B; C = './gradlew :app:installDebug';                              Want = 'deny'; Why = 'every connected device' }
    @{ N = 'gradle device tests on every device';      T = $B; C = './gradlew :app:connectedDebugAndroidTest';                 Want = 'deny' }
    @{ N = 'serial in front of the same command';      T = $B; C = 'ANDROID_SERIAL=emulator-5554 ./gradlew :app:connectedDebugAndroidTest'; Want = 'none' }
    @{ N = 'serial through env';                       T = $B; C = 'env ANDROID_SERIAL=emulator-5554 ./gradlew :app:connectedCheck'; Want = 'none' }
    @{ N = 'serial exported first';                    T = $B; C = 'export ANDROID_SERIAL=emulator-5554; ./gradlew :app:installDebug'; Want = 'none' }
    @{ N = 'serial exported, abbreviated task';        T = $B; C = 'export ANDROID_SERIAL=emulator-5554 && ./gradlew cC';      Want = 'none' }
    @{ N = 'plain assignment is not exported';         T = $B; C = 'ANDROID_SERIAL=emulator-5554; ./gradlew :app:installDebug'; Want = 'deny' }
    @{ N = 'prefix belongs to the first command only'; T = $B; C = 'ANDROID_SERIAL=emulator-5554 ./gradlew :app:assembleDebug && adb install app.apk'; Want = 'deny' }
    @{ N = 'the name only appears in text';            T = $B; C = 'echo "ANDROID_SERIAL=emulator-5554 is the test device"; adb install x.apk'; Want = 'deny' }
    @{ N = 'serial from a variable nobody set';        T = $B; C = 'ANDROID_SERIAL=$PHONE ./gradlew :app:installDebug';        Want = 'deny'; Why = 'cannot read' }
    @{ N = 'empty serial';                             T = $B; C = 'ANDROID_SERIAL= ./gradlew :app:installDebug';              Want = 'deny' }
    @{ N = 'PS: $env serial';                          T = $P; C = '$env:ANDROID_SERIAL=''emulator-5554''; .\gradlew.bat :app:installDebug'; Want = 'none' }
    @{ N = 'PS: $env serial with spaces';              T = $P; C = '$env:ANDROID_SERIAL = "emulator-5554"; .\gradlew.bat :app:connectedDebugAndroidTest'; Want = 'none' }
    @{ N = 'PS: a plain variable is not environment';  T = $P; C = '$ANDROID_SERIAL = ''emulator-5554''; .\gradlew.bat :app:installDebug'; Want = 'deny'; Why = 'PowerShell' }
    @{ N = 'PS: set is not environment';               T = $P; C = 'set ANDROID_SERIAL=emulator-5554; .\gradlew.bat :app:installDebug'; Want = 'deny' }
    @{ N = 'PS: gradle install unnamed';               T = $P; C = '.\gradlew.bat :app:installDebug';                          Want = 'deny' }
    @{ N = 'PS: upper-case names (Turkish locale)';    T = $P; C = '.\GRADLEW.BAT :app:installDebug';                          Want = 'deny' }
    @{ N = 'PS: upper-case adb (Turkish locale)';      T = $P; C = 'ADB.EXE install x.apk';                                    Want = 'deny' }
    # ---- which Gradle tasks touch devices ----
    @{ N = 'build, unit tests, lint';                  T = $B; C = './gradlew :app:assembleDebug :app:testDebugUnitTest lintDebug'; Want = 'none' }
    @{ N = 'installDist is not a device task';         T = $B; C = './gradlew installDist';                                    Want = 'none' }
    @{ N = 'git hooks task';                           T = $B; C = './gradlew :app:installDebugGitHooks';                      Want = 'none' }
    @{ N = 'asking about a task';                      T = $B; C = './gradlew help --task installDebug';                       Want = 'none' }
    @{ N = 'excluding a device task';                  T = $B; C = './gradlew build -x connectedCheck';                        Want = 'none' }
    @{ N = 'dry run';                                  T = $B; C = './gradlew :app:installDebug --dry-run';                    Want = 'none' }
    @{ N = 'daemon stop, task list';                   T = $B; C = './gradlew --stop && ./gradlew tasks --all';                Want = 'none' }
    @{ N = 'compile abbreviation';                     T = $B; C = './gradlew :app:compileDebugKotlin cT';                     Want = 'none' }
    @{ N = 'install abbreviation';                     T = $B; C = './gradlew :app:iD';                                        Want = 'deny' }
    @{ N = 'connected test abbreviation';              T = $B; C = './gradlew cDAT';                                           Want = 'deny' }
    @{ N = 'lower-case task name';                     T = $B; C = './gradlew :app:installdebug';                              Want = 'deny' }
    @{ N = 'uninstall all';                            T = $B; C = './gradlew :app:uninstallAll';                              Want = 'deny' }
    @{ N = 'baseline profile generation';              T = $B; C = './gradlew :app:generateBaselineProfile';                   Want = 'deny' }
    @{ N = 'an injected property is not a name';       T = $B; C = './gradlew -Pandroid.injected.device.serial=emulator-5554 :app:installDebug'; Want = 'deny' }
    # ---- wrappers run the command too ----
    @{ N = 'cmd /c';                                   T = $B; C = 'cmd /c gradlew.bat :app:installDebug';                     Want = 'deny' }
    @{ N = 'cmd /d /c';                                T = $B; C = 'cmd /d /c gradlew.bat :app:installDebug';                  Want = 'deny' }
    @{ N = 'bash gradlew';                             T = $B; C = 'bash gradlew :app:installDebug';                           Want = 'deny' }
    @{ N = 'bash -c';                                  T = $B; C = 'bash -c "adb install x.apk"';                              Want = 'deny' }
    @{ N = 'bash -c, named';                           T = $B; C = 'bash -c "adb -s emulator-5554 install x.apk"';             Want = 'none' }
    @{ N = 'sh -ec';                                   T = $B; C = 'sh -ec "adb install x.apk"';                               Want = 'deny' }
    @{ N = 'xargs';                                    T = $B; C = 'ls *.apk | xargs -n1 adb install';                         Want = 'deny' }
    @{ N = 'xargs, named';                             T = $B; C = 'ls *.apk | xargs adb -s emulator-5554 install';            Want = 'none' }
    @{ N = 'find -exec';                               T = $B; C = 'find . -name ''*.apk'' -exec adb install {} \;';           Want = 'deny' }
    @{ N = 'sudo';                                     T = $B; C = 'sudo -u me adb install x.apk';                             Want = 'deny' }
    @{ N = 'nice';                                     T = $B; C = 'nice adb install x.apk';                                   Want = 'deny' }
    @{ N = 'eval';                                     T = $B; C = 'eval "adb install x.apk"';                                 Want = 'deny' }
    @{ N = 'output captured';                          T = $B; C = 'OUT=$(adb install x.apk)';                                 Want = 'deny' }
    @{ N = 'substitution inside an echo';              T = $B; C = 'echo "$(adb install x.apk)"';                              Want = 'deny' }
    @{ N = 'if with an unnamed install';               T = $B; C = 'if adb install x.apk; then echo ok; fi';                   Want = 'deny' }
    @{ N = 'if with a named read';                     T = $B; C = 'if adb -s emulator-5554 shell pm list packages | grep -q com.x; then echo yes; fi'; Want = 'none' }
    @{ N = 'path variable, named call';                T = $B; C = 'ADB=/c/Sdk/platform-tools/adb; "$ADB" -s emulator-5554 shell getprop'; Want = 'none' }
    @{ N = 'path variable, unnamed call';              T = $B; C = 'ADB=/c/Sdk/platform-tools/adb; "$ADB" install x.apk';      Want = 'deny' }
    @{ N = 'path from which, unnamed call';            T = $B; C = 'ADB=$(which adb); $ADB install x.apk';                     Want = 'deny' }
    @{ N = 'quoted path with spaces';                  T = $B; C = '"/c/Program Files/Android/platform-tools/adb.exe" install x.apk'; Want = 'deny' }
    @{ N = 'PS: adb by full path, unnamed';            T = $P; C = '& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install x.apk'; Want = 'deny' }
    @{ N = 'PS: adb through a variable, named';        T = $P; C = '$adb = "C:\Sdk\platform-tools\adb.exe"; & $adb -s emulator-5554 shell getprop'; Want = 'none' }
    @{ N = 'PS: adb through Join-Path, unnamed';       T = $P; C = '$adb = Join-Path $env:LOCALAPPDATA ''Android\Sdk\platform-tools\adb.exe''; & $adb install x.apk'; Want = 'deny' }
    @{ N = 'PS: backtick lines, named';                T = $P; C = "adb ```n  -s emulator-5554 ```n  install x.apk";            Want = 'none' }
    @{ N = 'PS: backtick lines, unnamed';              T = $P; C = "adb ```n  install x.apk";                                   Want = 'deny' }
    @{ N = 'PS: output captured, unnamed';             T = $P; C = '$r = adb install x.apk';                                   Want = 'deny' }
    @{ N = 'PS: output captured, named';               T = $P; C = '$out = adb -s emulator-5554 shell getprop ro.build.version.sdk'; Want = 'none' }
    @{ N = 'PS: Start-Process, unnamed';               T = $P; C = 'Start-Process adb -ArgumentList ''install'',''x.apk'' -Wait'; Want = 'deny' }
    @{ N = 'PS: Start-Process, named';                 T = $P; C = 'Start-Process adb -ArgumentList ''-s'',''emulator-5554'',''install'',''x.apk'' -Wait'; Want = 'none' }
    @{ N = 'PS: Start-Process gradle';                 T = $P; C = 'Start-Process .\gradlew.bat -ArgumentList '':app:installDebug'' -Wait -NoNewWindow'; Want = 'deny' }
    @{ N = 'PS: Invoke-Expression';                    T = $P; C = 'Invoke-Expression "adb install x.apk"';                    Want = 'deny' }
    @{ N = 'PS: iex';                                  T = $P; C = 'iex ''adb install x.apk''';                                Want = 'deny' }
    @{ N = 'PS: pwsh -Command, unquoted';              T = $P; C = 'pwsh -NoProfile -Command adb install x.apk';               Want = 'deny' }
    @{ N = 'PS: pwsh -com, quoted';                    T = $P; C = 'pwsh -nop -com "adb install x.apk"';                       Want = 'deny' }
    @{ N = 'PS: foreach over literal serials';         T = $P; C = 'foreach ($s in ''emulator-5554'',''emulator-5556'') { adb -s $s install x.apk }'; Want = 'none' }
    @{ N = 'PS: a comment with an apostrophe';         T = $P; C = "# don't forget`nadb install x.apk";                        Want = 'deny' }
    # ---- the lock tool wraps a command in a string ----
    @{ N = 'lock tool, unnamed device run (bash)';     T = $B; C = "$lock -Run -Folder /c/locks -Name emulator-5554 -Task t -Shell bash -Command './gradlew :app:connectedDebugAndroidTest'"; Want = 'deny' }
    @{ N = 'lock tool, named device run (bash)';       T = $B; C = "$lock -Run -Folder /c/locks -Name emulator-5554 -Task t -Shell bash -Command 'ANDROID_SERIAL=emulator-5554 ./gradlew :app:connectedDebugAndroidTest'"; Want = 'none' }
    @{ N = 'lock tool, shortened -Com';                T = $B; C = "$lock -Run -Folder /c/locks -Name emulator-5554 -Task t -Com 'adb install x.apk'"; Want = 'deny' }
    @{ N = 'lock tool, plain build (PowerShell)';      T = $P; C = 'pwsh -NoProfile -File C:\Users\me\.claude\tools\lock.ps1 -Run -Folder C:\locks -Name app-build -Task build -Command ''.\gradlew.bat :app:assembleDebug'''; Want = 'none' }
    @{ N = 'lock tool, named install (PowerShell)';    T = $P; C = 'pwsh -NoProfile -File C:\Users\me\.claude\tools\lock.ps1 -Run -Folder C:\locks -Name emulator-5554 -Task t -Command ''$env:ANDROID_SERIAL = "emulator-5554"; .\gradlew.bat :app:installDebug'''; Want = 'none' }
    # ---- loops, lists and variables that carry the command ----
    @{ N = 'PS: loop over a list nobody can read, unnamed'; T = $P; C = 'foreach ($f in $apks) { adb install $f }';                       Want = 'deny'; Why = 'names no device' }
    @{ N = 'PS: loop over variants, gradle unnamed';        T = $P; C = 'foreach ($v in $variants) { .\gradlew.bat :app:installDebug }';  Want = 'deny' }
    @{ N = 'PS: loop over serials nobody can read';         T = $P; C = 'foreach ($s in $serials) { adb -s $s install x.apk }';           Want = 'deny'; Why = 'cannot read' }
    @{ N = 'PS: loop over files, named device';             T = $P; C = 'foreach ($a in $apks) { adb -s emulator-5554 install $a }';      Want = 'none' }
    @{ N = 'PS: loop over an @( ) list of serials';         T = $P; C = 'foreach ($s in @(''emulator-5554'', ''emulator-5556'')) { adb -s $s install x.apk }'; Want = 'none' }
    @{ N = 'PS: pipeline loop, unnamed';                    T = $P; C = '$apks | ForEach-Object { adb install $_ }';                      Want = 'deny' }
    @{ N = 'PS: argument list in a variable, named';        T = $P; C = '$a = ''-s'', ''emulator-5554'', ''shell'', ''getprop''; adb $a'; Want = 'none' }
    @{ N = 'PS: argument list in a variable, unnamed';      T = $P; C = '$a = ''install'', ''x.apk''; adb @a';                            Want = 'deny' }
    @{ N = 'PS: splat nobody can read';                     T = $P; C = 'adb @adbArgs';                                                   Want = 'deny'; Why = 'cannot read' }
    @{ N = 'PS: tool path from Get-Command, unnamed';       T = $P; C = '$adb = Get-Command adb; & $adb.Source install x.apk';            Want = 'deny' }
    @{ N = 'PS: tool path from Get-Command, named';         T = $P; C = '$adb = Get-Command adb; & $adb.Source -s emulator-5554 install x.apk'; Want = 'none' }
    @{ N = 'tool and serial in one variable';               T = $B; C = 'ADB="adb -s emulator-5554"; $ADB shell getprop';                 Want = 'none' }
    @{ N = 'tool in a variable, serial unreadable';         T = $B; C = 'ADB="adb -s $PHONE"; $ADB shell getprop';                        Want = 'deny'; Why = 'cannot read' }
    @{ N = 'arguments nobody can read';                     T = $B; C = 'adb $ARGS';                                                      Want = 'deny'; Why = 'cannot read' }
    @{ N = 'arguments passed through';                      T = $B; C = 'adb "$@"';                                                       Want = 'deny'; Why = 'cannot read' }
    @{ N = 'arguments passed through, named';               T = $B; C = 'adb -s emulator-5554 "$@"';                                      Want = 'none' }
    @{ N = 'arguments in a variable, named';                T = $B; C = 'ARGS="-s emulator-5554 shell getprop"; adb $ARGS';               Want = 'none' }
    @{ N = 'arguments in a variable, unnamed';              T = $B; C = 'ARGS="install x.apk"; adb $ARGS';                                Want = 'deny'; Why = 'names no device' }
    @{ N = 'loop variable as the command, one installs';    T = $B; C = 'for c in devices install; do adb $c x.apk; done';                Want = 'deny' }
    @{ N = 'loop variable as the command, none touches';    T = $B; C = 'for c in devices version; do adb $c; done';                      Want = 'none' }
    @{ N = 'gradle task built from a loop variable';        T = $B; C = 'for v in Debug Release; do ./gradlew install$v; done';           Want = 'deny' }
    @{ N = 'gradle task in a variable';                     T = $B; C = 'T=installDebug; ./gradlew $T';                                   Want = 'deny' }
    # ---- environment handed on, set late, or taken away ----
    @{ N = 'PS tool: bash -c with its own serial';          T = $P; C = 'bash -c "ANDROID_SERIAL=emulator-5554 ./gradlew installDebug"';  Want = 'none' }
    @{ N = 'PS tool: bash -c unnamed';                      T = $P; C = 'bash -c "./gradlew installDebug"';                               Want = 'deny' }
    @{ N = 'serial in front of bash -c';                    T = $B; C = 'ANDROID_SERIAL=emulator-5554 bash -c ''./gradlew installDebug'''; Want = 'none' }
    @{ N = 'serial through env behind a wrapper';           T = $B; C = 'timeout 900 env ANDROID_SERIAL=emulator-5554 ./gradlew cDAT';    Want = 'none' }
    @{ N = 'serial through env, wrapper, bash -c';          T = $B; C = 'timeout 60 env ANDROID_SERIAL=emulator-5554 bash -c ''./gradlew installDebug'''; Want = 'none' }
    @{ N = 'timeout pwsh -c, unnamed';                      T = $B; C = 'timeout 60 pwsh -c "adb install x.apk"';                         Want = 'deny' }
    @{ N = 'cmd /c with set, named';                        T = $B; C = 'cmd /c "set ANDROID_SERIAL=emulator-5554&& gradlew.bat installDebug"'; Want = 'none' }
    @{ N = 'serial exported after the command used it';     T = $B; C = 'OUT=$(adb install x.apk); export ANDROID_SERIAL=emulator-5554';  Want = 'deny' }
    @{ N = 'serial exported, used inside $( ), then unset'; T = $B; C = 'export ANDROID_SERIAL=emulator-5554; SDK=$(adb shell getprop ro.build.version.sdk); unset ANDROID_SERIAL'; Want = 'none' }
    @{ N = 'serial unset before the command';               T = $B; C = 'export ANDROID_SERIAL=emulator-5554; unset ANDROID_SERIAL; ./gradlew installDebug'; Want = 'deny' }
    @{ N = 'serial in front of bash with a here-document';  T = $B; C = "ANDROID_SERIAL=emulator-5554 bash <<'EOF'`n./gradlew installDebug`nEOF"; Want = 'none' }
    @{ N = 'PS: Set-Item Env';                              T = $P; C = 'Set-Item Env:ANDROID_SERIAL ''emulator-5554''; .\gradlew.bat :app:installDebug'; Want = 'none' }
    @{ N = 'PS: Set-Item -Path Env -Value';                 T = $P; C = 'Set-Item -Path Env:ANDROID_SERIAL -Value emulator-5554; .\gradlew.bat :app:installDebug'; Want = 'none' }
    @{ N = 'PS: Remove-Item Env before the command';        T = $P; C = '$env:ANDROID_SERIAL = ''emulator-5554''; Remove-Item Env:ANDROID_SERIAL; .\gradlew.bat :app:installDebug'; Want = 'deny' }
    @{ N = 'PS: pwsh -c keeps the serial set before it';    T = $P; C = '$env:ANDROID_SERIAL = ''emulator-5554''; pwsh -c ".\gradlew.bat :app:installDebug"; Remove-Item Env:ANDROID_SERIAL'; Want = 'none' }
    # ---- here-documents and quoting ----
    @{ N = 'here-document with a backslash word';           T = $B; C = "cat >> notes.md <<\EOF`nadb install x.apk`nEOF";                  Want = 'none' }
    @{ N = 'here-document fed to a wrapped shell';          T = $B; C = "timeout 60 bash <<EOF`nadb install x.apk`nEOF";                   Want = 'deny' }
    @{ N = 'here-document fed to a shell, then a pipe';     T = $B; C = "bash <<'EOF' 2>&1 | tail -5`nadb install x.apk`nEOF";             Want = 'deny' }
    @{ N = 'here-document piped into a shell';              T = $B; C = "cat <<EOF | bash`nadb install x.apk`nEOF";                        Want = 'deny' }
    @{ N = 'ANSI-C quotes before the command';              T = $B; C = 'echo $''it\''s''; adb install ''x.apk''';                        Want = 'deny' }
    @{ N = 'commit message with a here-document';           T = $B; C = "git commit -m `"`$(cat <<'EOF'`nfix: don't run adb install or ./gradlew installDebug unnamed`nEOF`n)`""; Want = 'none' }
    # ---- which adb commands and Gradle tasks touch devices ----
    @{ N = 'adb forward --list reaches no device';          T = $B; C = 'adb forward --list';                                             Want = 'none' }
    @{ N = 'adb forward needs a device';                    T = $B; C = 'adb forward tcp:8080 tcp:8080';                                  Want = 'deny' }
    @{ N = 'adb reverse --list needs a device';             T = $B; C = 'adb reverse --list';                                             Want = 'deny' }
    @{ N = 'adb exec-in';                                   T = $B; C = 'adb exec-in cat';                                                Want = 'deny' }
    @{ N = 'adb reconnect';                                 T = $B; C = 'adb reconnect';                                                  Want = 'deny' }
    @{ N = 'adb help, pair, mdns';                          T = $B; C = 'adb help; adb pair 127.0.0.1:37000 123456; adb mdns services';   Want = 'none' }
    @{ N = 'gradle through the wrapper jar';                T = $B; C = 'java -jar gradle/wrapper/gradle-wrapper.jar installDebug';       Want = 'deny' }
    @{ N = 'checksum of the wrapper jar';                   T = $B; C = 'sha256sum gradle/wrapper/gradle-wrapper.jar';                    Want = 'none' }
    @{ N = 'a short task that may be innocent gets a hint'; T = $B; C = './gradlew uLB';                                                  Want = 'deny'; Why = 'full name' }
    @{ N = 'the same task by its full name';                T = $B; C = './gradlew updateLintBaseline';                                   Want = 'none' }
    @{ N = 'connectedAndroidTest, shortest form';           T = $B; C = './gradlew cAT';                                                  Want = 'deny' }
    @{ N = 'eval without quotes';                           T = $B; C = 'eval adb install x.apk';                                         Want = 'deny' }
    # ---- a sub-agent only reads from a physical device (the owner's own) ----
    @{ N = 'helper: install on the phone';                  A = $true; T = $B; C = 'adb -s R58M123ABC install -r app.apk';                 Want = 'deny'; Why = 'physical device' }
    @{ N = 'lead: install on the phone';                               T = $B; C = 'adb -s R58M123ABC install -r app.apk';                 Want = 'none' }
    @{ N = 'helper: install on its emulator';               A = $true; T = $B; C = 'adb -s emulator-5554 install -r app.apk';              Want = 'none' }
    @{ N = 'helper: emulator by local address';             A = $true; T = $B; C = 'adb -s 127.0.0.1:5555 shell am start -n com.x/.Main';  Want = 'none' }
    @{ N = 'helper: a phone over wifi is physical';         A = $true; T = $B; C = 'adb -s 192.168.1.20:5555 uninstall com.x';             Want = 'deny' }
    @{ N = 'helper: read the phone log';                    A = $true; T = $B; C = 'adb -s R58M123ABC logcat -d -b crash';                 Want = 'none' }
    @{ N = 'helper: clear the phone log';                   A = $true; T = $B; C = 'adb -s R58M123ABC logcat -c';                          Want = 'deny' }
    @{ N = 'helper: screenshot of the phone';               A = $true; T = $B; C = 'adb -s R58M123ABC exec-out screencap -p > shot.png';   Want = 'none' }
    @{ N = 'helper: screenshot saved on the phone';         A = $true; T = $B; C = 'adb -s R58M123ABC shell screencap -p /sdcard/s.png';   Want = 'deny' }
    @{ N = 'helper: pull a file';                           A = $true; T = $B; C = 'adb -s R58M123ABC pull /sdcard/Download/x.txt .';      Want = 'none' }
    @{ N = 'helper: push a file';                           A = $true; T = $B; C = 'adb -s R58M123ABC push x.txt /sdcard/';                Want = 'deny' }
    @{ N = 'helper: crash records';                         A = $true; T = $B; C = 'adb -s R58M123ABC shell dumpsys dropbox --print data_app_crash'; Want = 'none' }
    @{ N = 'helper: dumpsys with a device-side filter';     A = $true; T = $B; C = 'adb -s R58M123ABC shell "dumpsys battery | grep level"'; Want = 'none' }
    @{ N = 'helper: dumpsys that resets statistics';        A = $true; T = $B; C = 'adb -s R58M123ABC shell dumpsys batterystats --reset'; Want = 'deny' }
    @{ N = 'helper: package list';                          A = $true; T = $B; C = 'adb -s R58M123ABC shell pm list packages -3';          Want = 'none' }
    @{ N = 'helper: clearing app data';                     A = $true; T = $B; C = 'adb -s R58M123ABC shell pm clear com.x';               Want = 'deny' }
    @{ N = 'helper: starting the app';                      A = $true; T = $B; C = 'adb -s R58M123ABC shell am start -n com.x/.Main';      Want = 'deny' }
    @{ N = 'helper: tapping the screen';                    A = $true; T = $B; C = 'adb -s R58M123ABC shell input tap 100 200';            Want = 'deny' }
    @{ N = 'helper: reading a setting';                     A = $true; T = $B; C = 'adb -s R58M123ABC shell settings get global animator_duration_scale'; Want = 'none' }
    @{ N = 'helper: changing a setting';                    A = $true; T = $B; C = 'adb -s R58M123ABC shell settings put global animator_duration_scale 0'; Want = 'deny' }
    @{ N = 'helper: reading app files of a debug build';    A = $true; T = $B; C = 'adb -s R58M123ABC exec-out run-as com.x cat databases/app.db > app.db'; Want = 'none' }
    @{ N = 'helper: deleting app files';                    A = $true; T = $B; C = 'adb -s R58M123ABC shell run-as com.x rm -rf databases'; Want = 'deny' }
    @{ N = 'helper: a harmless word hiding a second command'; A = $true; T = $B; C = 'adb -s R58M123ABC shell echo "done; rm -rf /sdcard/Download"'; Want = 'deny' }
    @{ N = 'helper: writing a file on the phone';           A = $true; T = $B; C = 'adb -s R58M123ABC shell "getprop > /sdcard/props.txt"'; Want = 'deny' }
    @{ N = 'helper: errors thrown away is still reading';   A = $true; T = $B; C = 'adb -s R58M123ABC shell "ls /sdcard/Download 2>/dev/null"'; Want = 'none' }
    @{ N = 'helper: an interactive shell';                  A = $true; T = $B; C = 'adb -s R58M123ABC shell';                              Want = 'deny' }
    @{ N = 'helper: a device-side command nobody can read'; A = $true; T = $B; C = 'adb -s R58M123ABC shell $CMD';                         Want = 'deny'; Why = 'cannot read' }
    @{ N = 'helper: a shell inside the device shell';       A = $true; T = $B; C = 'adb -s R58M123ABC shell sh -c "getprop"';              Want = 'deny' }
    @{ N = 'helper: waiting, then a change';                A = $true; T = $B; C = 'adb -s R58M123ABC wait-for-device shell rm /sdcard/x'; Want = 'deny' }
    @{ N = 'helper: waiting, then reading';                 A = $true; T = $B; C = 'adb -s R58M123ABC wait-for-device shell getprop sys.boot_completed'; Want = 'none' }
    @{ N = 'helper: reboot';                                A = $true; T = $B; C = 'adb -s R58M123ABC reboot';                             Want = 'deny' }
    @{ N = 'helper: gradle install on the phone';           A = $true; T = $B; C = 'ANDROID_SERIAL=R58M123ABC ./gradlew :app:installDebug'; Want = 'deny'; Why = 'physical device' }
    @{ N = 'helper: gradle tests on its emulator';          A = $true; T = $B; C = 'ANDROID_SERIAL=emulator-5554 ./gradlew :app:connectedDebugAndroidTest'; Want = 'none' }
    @{ N = 'lead: gradle install on the phone';                        T = $B; C = 'ANDROID_SERIAL=R58M123ABC ./gradlew :app:installDebug'; Want = 'none' }
    @{ N = 'helper: unnamed is still unnamed';              A = $true; T = $B; C = 'adb install app.apk';                                  Want = 'deny'; Why = 'names no device' }
    @{ N = 'helper PS: install on the phone';               A = $true; T = $P; C = 'adb -s R58M123ABC install app.apk';                    Want = 'deny' }
    @{ N = 'helper PS: gradle on the phone';                A = $true; T = $P; C = '$env:ANDROID_SERIAL = ''R58M123ABC''; .\gradlew.bat :app:installDebug'; Want = 'deny' }
    @{ N = 'helper PS: reading the phone log';              A = $true; T = $P; C = 'adb -s R58M123ABC logcat -d | Select-String FATAL';    Want = 'none' }
    @{ N = 'helper: lock tool wrapping a phone install';    A = $true; T = $B; C = "$lock -Run -Folder /c/locks -Name R58M123ABC -Task t -Shell bash -Command 'adb -s R58M123ABC install app.apk'"; Want = 'deny' }
    # ---- a sub-agent never stops every build daemon on the machine ----
    @{ N = 'helper: gradlew --stop';                        A = $true; T = $B; C = './gradlew --stop';                                     Want = 'deny'; Why = 'every build daemon' }
    @{ N = 'lead: gradlew --stop';                                     T = $B; C = './gradlew --stop';                                     Want = 'none' }
    @{ N = 'helper PS: gradlew --stop';                     A = $true; T = $P; C = '.\gradlew.bat --stop';                                 Want = 'deny' }
    @{ N = 'helper: taskkill java by name';                 A = $true; T = $B; C = 'taskkill //F //IM java.exe';                           Want = 'deny' }
    @{ N = 'helper PS: taskkill java by name';              A = $true; T = $P; C = 'taskkill /F /IM java.exe';                             Want = 'deny' }
    @{ N = 'helper: taskkill by a filter';                  A = $true; T = $P; C = 'taskkill /F /FI "IMAGENAME eq java.exe"';              Want = 'deny' }
    @{ N = 'helper: taskkill by process id';                A = $true; T = $P; C = 'taskkill /F /PID 12345';                               Want = 'none' }
    @{ N = 'helper: taskkill of another program';           A = $true; T = $P; C = 'taskkill /F /IM notepad.exe';                          Want = 'none' }
    @{ N = 'helper PS: Stop-Process by name';               A = $true; T = $P; C = 'Stop-Process -Name java -Force';                       Want = 'deny' }
    @{ N = 'helper PS: Get-Process piped into Stop-Process'; A = $true; T = $P; C = 'Get-Process java -ErrorAction SilentlyContinue | Stop-Process -Force'; Want = 'deny' }
    @{ N = 'helper PS: Stop-Process by id';                 A = $true; T = $P; C = 'Stop-Process -Id 12345';                               Want = 'none' }
    @{ N = 'helper: pkill gradle';                          A = $true; T = $B; C = 'pkill -f GradleDaemon';                                Want = 'deny' }
    @{ N = 'helper: killall java';                          A = $true; T = $B; C = 'killall java';                                         Want = 'deny' }
    @{ N = 'helper: pgrep piped into kill';                 A = $true; T = $B; C = 'pgrep -f gradle | xargs kill -9';                      Want = 'deny' }
    @{ N = 'helper: kill by process id';                    A = $true; T = $B; C = 'kill -9 12345';                                        Want = 'none' }
    @{ N = 'helper: a plain build';                         A = $true; T = $B; C = './gradlew :app:assembleDebug';                         Want = 'none' }
    @{ N = 'lead: taskkill java by name';                              T = $P; C = 'taskkill /F /IM java.exe';                             Want = 'none' }
    @{ N = 'helper: text that only mentions it';            A = $true; T = $B; C = 'echo "never run ./gradlew --stop or taskkill /IM java.exe"'; Want = 'none' }
    # ---- list, filter, then kill: a command that selects Java-family processes and kills what it found ----
    @{ N = 'helper PS: filter java, kill each by id';       A = $true; T = $P; C = 'Get-CimInstance Win32_Process -Filter "Name=''java.exe''" | Where-Object { $_.CommandLine -match ''GradleDaemon'' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }'; Want = 'deny' }
    @{ N = 'helper PS: Get-Process java, kill each by id';  A = $true; T = $P; C = 'Get-Process java -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force }'; Want = 'deny' }
    @{ N = 'helper PS: the Kill method in a loop';          A = $true; T = $P; C = 'Get-Process java | ForEach-Object { $_.Kill() }';      Want = 'deny' }
    @{ N = 'helper PS: the Kill method on a list';          A = $true; T = $P; C = '(Get-Process java).Kill()';                            Want = 'deny' }
    @{ N = 'helper PS: id taken from Get-Process';          A = $true; T = $P; C = 'Stop-Process -Id (Get-Process java).Id -Force';        Want = 'deny' }
    @{ N = 'helper PS: list kept in a variable';            A = $true; T = $P; C = '$p = Get-Process java; $p | Stop-Process -Force';      Want = 'deny' }
    @{ N = 'helper PS: name with wildcards';                A = $true; T = $P; C = 'Stop-Process -Name *java* -Force';                     Want = 'deny' }
    @{ N = 'helper PS: name in a variable';                 A = $true; T = $P; C = '$name = ''java''; Stop-Process -Name $name -Force';    Want = 'deny' }
    @{ N = 'helper PS: names from a loop';                  A = $true; T = $P; C = 'foreach ($n in ''java'',''javaw'') { Stop-Process -Name $n -Force }'; Want = 'deny' }
    @{ N = 'helper PS: terminate through CIM';              A = $true; T = $P; C = 'Get-CimInstance Win32_Process -Filter "Name = ''java.exe''" | Invoke-CimMethod -MethodName Terminate'; Want = 'deny' }
    @{ N = 'helper PS: wmic by command line';               A = $true; T = $P; C = 'wmic process where "CommandLine like ''%GradleDaemon%''" call terminate'; Want = 'deny' }
    @{ N = 'helper: jps, grep, xargs kill';                 A = $true; T = $B; C = 'jps | grep GradleDaemon | awk ''{print $1}'' | xargs kill -9'; Want = 'deny' }
    @{ N = 'helper: ps, grep gradle, xargs kill';           A = $true; T = $B; C = 'ps aux | grep -i gradle | grep -v grep | awk ''{print $2}'' | xargs kill -9'; Want = 'deny' }
    @{ N = 'helper: kill what jps found';                   A = $true; T = $B; C = 'kill -9 $(jps | grep GradleDaemon | cut -d'' '' -f1)'; Want = 'deny' }
    @{ N = 'helper: kill what pgrep found, backticks';      A = $true; T = $B; C = 'kill -9 `pgrep java`';                                 Want = 'deny' }
    @{ N = 'helper: loop over jps output, taskkill each';   A = $true; T = $B; C = 'for pid in $(jps | grep GradleDaemon | awk ''{print $1}''); do taskkill //F //PID $pid; done'; Want = 'deny' }
    @{ N = 'helper via Bash: powershell Stop-Process java'; A = $true; T = $B; C = 'powershell -NoProfile -Command "Stop-Process -Name java -Force"'; Want = 'deny' }
    # ... and what must keep working: other programs, written process ids, folder names, text
    @{ N = 'helper: another program whose name starts alike'; A = $true; T = $B; C = 'pkill -f javascript-bundler';                        Want = 'none' }
    @{ N = 'helper PS: another program, name starts alike'; A = $true; T = $P; C = 'Stop-Process -Name javascript-runner';                 Want = 'none' }
    @{ N = 'helper PS: a folder name is not a process';     A = $true; T = $P; C = 'Set-Location D:\kotlin-proj && Get-Process node | Stop-Process'; Want = 'none' }
    @{ N = 'helper PS: node by name through a pipe';        A = $true; T = $P; C = 'Get-Process node | Stop-Process -Force';               Want = 'none' }
    @{ N = 'helper: a port holder by its id';               A = $true; T = $B; C = 'lsof -ti:8080 | xargs kill -9';                        Want = 'none' }
    @{ N = 'helper PS: a written id, then a message';       A = $true; T = $P; C = 'Stop-Process -Id 4242 -ErrorAction SilentlyContinue; Write-Host "java server stopped"'; Want = 'none' }
    @{ N = 'helper: searching the docs for a kill line';    A = $true; T = $B; C = 'grep -rn "Get-Process java | Stop-Process" docs/';     Want = 'none' }
    @{ N = 'helper: printing a warning about it';           A = $true; T = $B; C = 'echo "never run: Get-Process java | Stop-Process"';    Want = 'none' }
    @{ N = 'helper: git log search';                        A = $true; T = $B; C = 'git log --grep="java | kill"';                         Want = 'none' }
    @{ N = 'helper PS: Select-String for it';               A = $true; T = $P; C = 'Select-String -Path docs\*.md -Pattern ''gradle.*\| Stop-Process'''; Want = 'none' }
    @{ N = 'helper: a note that mentions it';               A = $true; T = $B; C = "cat >> docs/notes/x.md <<'EOF2'`nnever run: Get-Process java | Stop-Process`nEOF2"; Want = 'none' }
    @{ N = 'helper: stopping an app on its emulator';       A = $true; T = $B; C = 'adb -s emulator-5554 shell pkill -f com.example.kotlinapp'; Want = 'none' }
    @{ N = 'helper: emulator, pgrep piped into kill';       A = $true; T = $B; C = 'adb -s emulator-5554 shell "pgrep -f com.example.kotlinapp | xargs kill"'; Want = 'none' }
    # ---- Git Bash writes cmd //c ----
    @{ N = 'Git Bash cmd //c with a quoted command';                   T = $B; C = 'cmd //c "adb install x.apk"';                          Want = 'deny' }
    @{ N = 'Git Bash cmd //c gradle install';                          T = $B; C = 'cmd //c "gradlew.bat :app:installDebug"';              Want = 'deny' }
    @{ N = 'Git Bash cmd //c, named';                                  T = $B; C = 'cmd //c "adb -s emulator-5554 install x.apk"';         Want = 'none' }
    @{ N = 'helper: cmd //c taskkill java';                 A = $true; T = $B; C = 'cmd //c "taskkill /F /IM java.exe"';                   Want = 'deny' }
    @{ N = 'helper: cmd //c gradlew --stop';                A = $true; T = $B; C = 'cmd //c "gradlew.bat --stop"';                         Want = 'deny' }
    @{ N = 'helper: cmd //c install on the phone';          A = $true; T = $B; C = 'cmd //c "adb -s R58M123ABC install x.apk"';            Want = 'deny' }
    @{ N = 'helper: cmd //c set serial to the phone';       A = $true; T = $B; C = 'cmd //c "set ANDROID_SERIAL=R58M123ABC&& gradlew.bat installDebug"'; Want = 'deny' }
    # ---- a loop over serials: every item counts, not only the first ----
    @{ N = 'helper: loop over serials, one is the phone';   A = $true; T = $B; C = 'for s in emulator-5554 R58M123ABC; do adb -s $s install -r app.apk; done'; Want = 'deny'; Why = 'physical device' }
    @{ N = 'helper PS: loop over serials, one is the phone'; A = $true; T = $P; C = 'foreach ($s in ''emulator-5554'',''R58M123ABC'') { adb -s $s install -r app.apk }'; Want = 'deny' }
    @{ N = 'helper: loop over emulators only';              A = $true; T = $B; C = 'for s in emulator-5554 emulator-5556; do adb -s $s install -r app.apk; done'; Want = 'none' }
    @{ N = 'lead: loop over serials with the phone';                   T = $B; C = 'for s in emulator-5554 R58M123ABC; do adb -s $s install -r app.apk; done'; Want = 'none' }
    @{ N = 'helper: gradle in a loop over serials';         A = $true; T = $B; C = 'for s in emulator-5554 R58M123ABC; do ANDROID_SERIAL=$s ./gradlew installDebug; done'; Want = 'deny' }
    # ---- reading from the phone: ordinary signs are not variables ----
    @{ N = 'helper: device clock as a number';              A = $true; T = $B; C = 'adb -s R58M123ABC shell date +%s';                     Want = 'none' }
    @{ N = 'helper PS: device clock as a number';           A = $true; T = $P; C = 'adb -s R58M123ABC shell date +%s';                     Want = 'none' }
    @{ N = 'helper: file size with a format';               A = $true; T = $B; C = 'adb -s R58M123ABC shell stat -c %s /sdcard/Download/x.txt'; Want = 'none' }
    @{ N = 'helper: a percent sign in a search';            A = $true; T = $B; C = 'adb -s R58M123ABC shell "grep -c 100% /sdcard/Download/a.txt"'; Want = 'none' }
    @{ N = 'helper: a dollar anchor in a search';           A = $true; T = $B; C = 'adb -s R58M123ABC shell "logcat -d | grep ''Exception$''"'; Want = 'none' }
    @{ N = 'helper: a quoted arrow in a search';            A = $true; T = $B; C = 'adb -s R58M123ABC shell "logcat -d | grep ''>>>''"';   Want = 'none' }
    @{ N = 'helper: cd then list';                          A = $true; T = $B; C = 'adb -s R58M123ABC shell "cd /sdcard/Download && ls -la"'; Want = 'none' }
    @{ N = 'helper: app data as a tar stream';              A = $true; T = $B; C = 'adb -s R58M123ABC exec-out run-as com.x tar c databases > backup.tar'; Want = 'none' }
    @{ N = 'helper: unpacking a tar on the phone';          A = $true; T = $B; C = 'adb -s R58M123ABC shell run-as com.x tar x -f /sdcard/b.tar'; Want = 'deny' }
    @{ N = 'helper: run-as for another user';               A = $true; T = $B; C = 'adb -s R58M123ABC shell run-as com.x --user 0 cat files/a.txt'; Want = 'none' }
    @{ N = 'helper: screen layout to the output';           A = $true; T = $B; C = 'adb -s R58M123ABC exec-out uiautomator dump /dev/tty'; Want = 'none' }
    @{ N = 'helper: screen layout into a file on the phone'; A = $true; T = $B; C = 'adb -s R58M123ABC shell uiautomator dump';            Want = 'deny' }
    @{ N = 'helper: a command by its full path';            A = $true; T = $B; C = 'adb -s R58M123ABC shell /system/bin/ls /sdcard';       Want = 'none' }
    @{ N = 'helper: a command through toybox';              A = $true; T = $B; C = 'adb -s R58M123ABC shell toybox ls /sdcard';            Want = 'none' }
    @{ N = 'helper: the adb command in a variable';         A = $true; T = $B; C = 'CMD=logcat; adb -s R58M123ABC "$CMD" -d';              Want = 'none' }
    @{ N = 'helper: dumpsys settings is a read';            A = $true; T = $B; C = 'adb -s R58M123ABC shell dumpsys settings';             Want = 'none' }
    @{ N = 'helper: the idle whitelist, listed';            A = $true; T = $B; C = 'adb -s R58M123ABC shell dumpsys deviceidle whitelist'; Want = 'none' }
    # ---- ... and the changes that slipped through before ----
    @{ N = 'helper: the idle whitelist, changed';           A = $true; T = $B; C = 'adb -s R58M123ABC shell dumpsys deviceidle whitelist +com.x'; Want = 'deny' }
    @{ N = 'helper: logcat written to a file on the phone'; A = $true; T = $B; C = 'adb -s R58M123ABC logcat -d -f /sdcard/log.txt';       Want = 'deny' }
    @{ N = 'helper: dumpsys that forces a state';           A = $true; T = $B; C = 'adb -s R58M123ABC shell dumpsys deviceidle force-inactive'; Want = 'deny' }
    @{ N = 'helper: dumpsys reset-all';                     A = $true; T = $B; C = 'adb -s R58M123ABC shell dumpsys batterystats --reset-all'; Want = 'deny' }
    @{ N = 'helper: uniq with an output file';              A = $true; T = $B; C = 'adb -s R58M123ABC shell uniq /sdcard/a.txt /sdcard/b.txt'; Want = 'deny' }
    @{ N = 'helper: a name that only starts like the null device'; A = $true; T = $B; C = 'adb -s R58M123ABC shell "cat /sdcard/a 2> /dev/null_x"'; Want = 'deny' }
    @{ N = 'helper: a transport id does not say which device'; A = $true; T = $B; C = 'adb -t 3 install app.apk';                          Want = 'deny'; Why = 'transport id' }
    @{ N = 'helper: a transport id, device list';           A = $true; T = $B; C = 'adb -t 3 devices';                                     Want = 'none' }
    @{ N = 'adb -d ignores ANDROID_SERIAL';                            T = $B; C = 'ANDROID_SERIAL=emulator-5554 adb -d install -r app.apk'; Want = 'deny'; Why = 'names no device' }
    @{ N = 'adb -s wins over -d';                                      T = $B; C = 'adb -d -s emulator-5554 install -r app.apk';           Want = 'none' }
    # ---- a serial that comes from the environment or is exported by name ----
    @{ N = 'helper: serial from the environment is the phone';        A = $true; Env = 'R58M123ABC'; T = $B; C = 'adb install x.apk';          Want = 'deny'; Why = 'physical device' }
    @{ N = 'helper: gradle, environment serial is the phone';         A = $true; Env = 'R58M123ABC'; T = $B; C = './gradlew installDebug';     Want = 'deny'; Why = 'physical device' }
    @{ N = 'helper PS: gradle, environment serial is the phone';      A = $true; Env = 'R58M123ABC'; T = $P; C = '.\gradlew.bat installDebug'; Want = 'deny' }
    @{ N = 'helper: serial from the environment is an emulator';      A = $true; Env = 'emulator-5554'; T = $B; C = 'adb install x.apk';       Want = 'none' }
    @{ N = 'lead: serial from the environment is the phone';                     Env = 'R58M123ABC'; T = $B; C = 'adb install x.apk';          Want = 'none' }
    @{ N = 'helper: serial assigned, then exported by name';          A = $true; T = $B; C = 'ANDROID_SERIAL=R58M123ABC; export ANDROID_SERIAL; adb install x.apk'; Want = 'deny'; Why = 'physical device' }
    @{ N = 'helper: serial assigned, declare -x, gradle';             A = $true; T = $B; C = 'ANDROID_SERIAL=R58M123ABC; declare -x ANDROID_SERIAL; ./gradlew installDebug'; Want = 'deny' }
    @{ N = 'serial written together with -s';                                    T = $B; C = 'adb -semulator-5554 install x.apk';              Want = 'none' }
    @{ N = 'helper: phone serial written together with -s';           A = $true; T = $B; C = 'adb -sR58M123ABC install x.apk';                 Want = 'deny'; Why = 'physical device' }
    @{ N = 'helper: loop variable inside the serial';                 A = $true; T = $B; C = 'for h in 127.0.0.1 192.168.1.20; do adb -s $h:5555 install x.apk; done'; Want = 'deny'; Why = 'physical device' }
    @{ N = 'helper: loop variable as the device-side command';        A = $true; T = $B; C = 'for c in getprop "pm clear com.x"; do adb -s R58M123ABC shell $c; done'; Want = 'deny' }
    @{ N = 'serial in front of the command inside a loop';                       T = $B; C = 'for i in 1 2 3; do ANDROID_SERIAL=emulator-5554 ./gradlew connectedDebugAndroidTest; done'; Want = 'none' }
    @{ N = 'serial in front of the command after then';                          T = $B; C = 'if true; then ANDROID_SERIAL=emulator-5554 adb install x.apk; fi'; Want = 'none' }
    @{ N = 'another tool''s //k option is not cmd';                              T = $B; C = 'some-tool //k "adb install x.apk"';              Want = 'none' }
    # ---- kills whose target is not written, and what must not count as selecting Java ----
    @{ N = 'helper: xargs taskkill by process id from jps';           A = $true; T = $B; C = 'jps | grep GradleDaemon | cut -d'' '' -f1 | xargs taskkill //F //PID'; Want = 'deny' }
    @{ N = 'helper PS: taskkill with a computed process id';          A = $true; T = $P; C = 'jps | Select-String GradleDaemon | ForEach-Object { taskkill /F /PID ($_ -split '' '')[0] }'; Want = 'deny' }
    @{ N = 'helper: taskkill adb and java by name';                   A = $true; T = $B; C = 'taskkill //F //IM adb.exe //IM java.exe';        Want = 'deny' }
    @{ N = 'helper PS: taskkill adb and java by name';                A = $true; T = $P; C = 'taskkill /F /IM adb.exe /IM java.exe';           Want = 'deny' }
    @{ N = 'helper: kill what pgrep found, errors thrown away';       A = $true; T = $B; C = 'kill -9 $(pgrep -f GradleDaemon 2>/dev/null)';   Want = 'deny' }
    @{ N = 'helper: the bracket trick in grep';                       A = $true; T = $B; C = 'ps aux | grep ''[G]radleDaemon'' | awk ''{print $2}'' | xargs kill -9'; Want = 'deny' }
    @{ N = 'helper: an awk pattern selects the daemon';               A = $true; T = $B; C = 'ps aux | awk ''/GradleDaemon/ {print $2}'' | xargs kill -9'; Want = 'deny' }
    @{ N = 'helper PS: selected by the program''s path';              A = $true; T = $P; C = 'Get-Process | Where-Object { $_.Path -like ''*\jbr\bin\java.exe'' } | Stop-Process -Force'; Want = 'deny' }
    @{ N = 'helper PS: tskill java';                                  A = $true; T = $P; C = 'tskill java';                                    Want = 'deny' }
    @{ N = 'helper: a build in the background, stopped by its own id'; A = $true; T = $B; C = './gradlew :app:compileDebugKotlin & PID=$!; sleep 30; kill $PID'; Want = 'none' }
    @{ N = 'helper: its own emulator stopped after a build with a kotlin flag'; A = $true; T = $B; C = 'emulator -avd Pixel_7 -no-window & EMU=$!; ANDROID_SERIAL=emulator-5554 ./gradlew connectedDebugAndroidTest -Pkotlin.incremental=false; kill $EMU'; Want = 'none' }
    @{ N = 'helper PS: a build, then its own server stopped';         A = $true; T = $P; C = '.\gradlew.bat :app:compileDebugKotlin; if ($LASTEXITCODE) { Stop-Process -Id $serverPid }'; Want = 'none' }
    @{ N = 'helper: a folder with java in its name';                  A = $true; T = $B; C = 'cd java-backend && kill $(cat server.pid)';      Want = 'none' }
    @{ N = 'helper: a pid file with java in its name';                A = $true; T = $B; C = 'cat java-server.pid | xargs kill';               Want = 'none' }
    # ---- tar on the phone: only a stream ----
    @{ N = 'helper: tar with an archive file on the phone';           A = $true; T = $B; C = 'adb -s R58M123ABC shell run-as com.x tar c -f /sdcard/b.tar files'; Want = 'deny' }
    @{ N = 'helper: tar told to run a program';                       A = $true; T = $B; C = 'adb -s R58M123ABC shell "run-as com.x tar c --use-compress-program=''rm -rf files'' files"'; Want = 'deny' }
    @{ N = 'helper: tar stream written as cf -';                      A = $true; T = $B; C = 'adb -s R58M123ABC exec-out run-as com.x tar cf - databases > backup.tar'; Want = 'none' }
    # ---- long commands stay quick for a sub-agent too ----
    @{ N = 'helper: thirty thousand characters';            A = $true; T = $B; C = ('adb ' * 8000);                                        Want = 'none'; MaxSeconds = 8 }
    @{ N = 'helper: four thousand words after a kill word'; A = $true; T = $B; C = ('mytool --kill ' + ('file.kt ' * 4000));               Want = 'none'; MaxSeconds = 8 }
    @{ N = 'four thousand quoted words';                               T = $B; C = ('adb -s emulator-5554 shell echo ' + ('"a b" ' * 4000)); Want = 'none'; MaxSeconds = 8 }
    # ---- it fails open on input it cannot read, and stays quick ----
    @{ N = 'another tool';                             T = 'Read'; C = 'adb install x.apk';                                    Want = 'none' }
    @{ N = 'input that is not JSON';                   Raw = 'this is not json';                                               Want = 'none' }
    @{ N = 'empty input';                              Raw = '';                                                               Want = 'none' }
    @{ N = 'thirty thousand characters';               T = $B; C = ('adb ' * 8000);                                            Want = 'none'; MaxSeconds = 8 }
)

$pwsh = (Get-Process -Id $PID).Path
$results = $cases | ForEach-Object -ThrottleLimit 8 -Parallel {
    $c = $_
    $env:ANDROID_SERIAL = $c.Env                          # Env: the serial the guard's own environment carries (none unless the case says so)
    $json = if ($c.ContainsKey('Raw')) { $c.Raw } else {
        $payload = [ordered]@{ session_id = 'test'; hook_event_name = 'PreToolUse'; tool_name = $c.T; cwd = $(if ($c.Cwd) { $c.Cwd } elseif ($env:GUARD_TEST_CWD) { $env:GUARD_TEST_CWD } else { [IO.Path]::GetTempPath() }); tool_input = @{ command = $c.C } }     # Cwd: where the session stands; the temp folder (a throw-away project, free of the build lock) unless the case says otherwise
        if ($c.A) { $payload.agent_id = 'agent-test-1'; $payload.agent_type = 'android-developer' }     # A = the call comes from a sub-agent
        $payload | ConvertTo-Json -Depth 5 -Compress
    }
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $all = @($json | & $using:pwsh -NoProfile -File $using:guard 2>&1)
    $code = $LASTEXITCODE; $seconds = $watch.Elapsed.TotalSeconds
    $complaint = ($all | Where-Object { $_ -is [Management.Automation.ErrorRecord] } | Out-String).Trim()     # the guard writes here when it could not judge a call
    $out = ($all | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] } | Out-String).Trim()
    $got = 'none'; $reason = ''
    if ($out) { try { $d = ($out | ConvertFrom-Json).hookSpecificOutput; $got = $d.permissionDecision; $reason = $d.permissionDecisionReason } catch { $got = "unparsable: $out" } }
    if ($complaint -and -not $c.ContainsKey('Raw')) { $got = "error: $complaint" }
    $ok = ($got -eq $c.Want) -and ($code -eq 0) -and (-not $c.Why -or $reason -match $c.Why) -and (-not $c.MaxSeconds -or $seconds -lt $c.MaxSeconds)
    [pscustomobject]@{ Ok = $ok; Name = $c.N; Want = $c.Want; Got = $got; Code = $code; Seconds = [math]::Round($seconds, 1); Cmd = "$($c.C)".Substring(0, [math]::Min(120, "$($c.C)".Length)); Reason = $reason }
}
$failed = @($results | Where-Object { -not $_.Ok })
foreach ($f in $failed) { "FAIL  $($f.Name): want $($f.Want), got $($f.Got) (exit $($f.Code), $($f.Seconds)s)  <<  $($f.Cmd)" }
"$($results.Count - $failed.Count) of $($results.Count) guard cases passed"
if ($failed.Count) { exit 1 }
exit 0
