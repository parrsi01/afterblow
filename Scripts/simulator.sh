#!/bin/sh
# Prints the identifier of the iPhone simulator to use.
#
#   Scripts/simulator.sh                 one that is running, or else an iPhone with the newest iOS,
#                                        and one that folds only if there is no other
#   Scripts/simulator.sh "iPhone 17"     that model, with the newest iOS it is set up for
set -eu

xcrun simctl list devices available | awk -v wanted="${1:-}" '
    # One iOS can come in several parts, in any order.
    /^-- / { if ($0 != version) section++; version = $0 }
    /^ +iPhone/ {
        name = $0
        sub(/^ +/, "", name)
        sub(/ \([0-9A-F-]+\) \(.*$/, "", name)
        if (wanted != "" && name != wanted) next
        match($0, /[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+/)
        id = substr($0, RSTART, RLENGTH)
        if (wanted == "" && /\(Booted\)/) booted = id
        folds = (wanted == "" && name ~ /Duo/)
        if (folds && chosen != "") next
        # Sections are sorted by version, so the last one that has a match wins.
        if (section != chosenSection || chosenFolds) { chosen = id; chosenSection = section; chosenFolds = folds }
    }
    END {
        if (booted != "") chosen = booted
        if (chosen == "") exit 1
        print chosen
    }
' || {
    echo "No matching iPhone simulator. Install one in Xcode with Get in the run destination" >&2
    echo "menu, or with: xcodebuild -downloadPlatform iOS (about 8 GB)" >&2
    exit 1
}
