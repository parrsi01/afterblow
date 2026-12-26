#!/bin/sh
# Every n-th of the tests that play the game, as arguments for xcodebuild, so that several
# machines can share them. The second of four parts: Scripts/shard.sh 2 4
set -eu

grep -o 'func test[A-Za-z0-9]*' "$(dirname "$0")/../AfterblowUITests/GameTests.swift" |
    awk -v part="$1" -v parts="$2" 'NR % parts == part % parts { print "-only-testing:AfterblowUITests/GameTests/" $2 }'
