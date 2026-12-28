#!/bin/zsh
# Launcher/ 의 창이 없는 코드를 시험한다. 앱을 빌드하거나 켜지 않는다.
set -e
ROOT=${0:A:h:h}
CODE=$ROOT/src/sources/Launcher
[[ -d $CODE ]] || CODE=$ROOT/Launcher
WORK=$(mktemp -d)
trap 'rm -rf $WORK' EXIT
nice -n 15 swiftc -Onone -o $WORK/tests $ROOT/tests/*.swift \
  $CODE/{CrashReport,ForkIdentity,LaunchGroup,LaunchItem,LaunchItemStore,LauncherStrings,TabActivity}.swift
$WORK/tests
