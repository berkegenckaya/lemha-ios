#!/bin/zsh
# usage: cap.sh name lang [extra launch args...]
SIM=C7B28574-92BE-45D9-9C54-FD570D0EA1C9
OUT=${0:A:h}/raw; mkdir -p $OUT
name=$1; lang=$2; shift 2
xcrun simctl terminate $SIM com.ajans.lemha 2>/dev/null
xcrun simctl launch $SIM com.ajans.lemha -AppleLanguages "($lang)" -dbg_language $lang -dbg_onboarded 1 -dbg_debugPremium 1 "$@" >/dev/null
sleep ${WAIT:-4}
xcrun simctl io $SIM screenshot $OUT/${name}_$lang.png >/dev/null 2>&1 && echo ok $name $lang
