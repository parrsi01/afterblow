#!/bin/sh
# Some of the tests that play the game, as arguments for xcodebuild, so that several machines
# can share them.
#
#   Scripts/shard.sh 2 of 4     every fourth, beginning with the second
#   Scripts/shard.sh folds      those that show whether the game fits a phone that folds
set -eu

tests="$(dirname "$0")/../AfterblowUITests/GameTests.swift"

if [ "$1" = folds ]; then
    for name in EveryMenuOpensAndLeadsBack EveryMenuFitsOnAPhoneThatFolds ThePadStaysAndTheOtherKindFollowsTheThumb \
        ASurgeThatLandsHasItsCutscene TwoPlayersShareTheScreen AFightGoesOnWhenThePhoneIsOpened AFightWaitsWhileThePlayerIsAway; do
        grep -q "func test$name()" "$tests" || { echo "There is no test$name any more" >&2; exit 1; }
        echo "-only-testing:AfterblowUITests/GameTests/test$name"
    done
else
    grep -o 'func test[A-Za-z0-9]*' "$tests" |
        awk -v part="$1" -v parts="$3" 'NR % parts == part % parts { print "-only-testing:AfterblowUITests/GameTests/" $2 }'
fi
