#!/bin/sh
# Prints the identifier of the iPhone simulator to use.
#
#   Scripts/simulator.sh                 one that is running, or else a newest-iOS iPhone
#   Scripts/simulator.sh "iPhone 17"     that model, with the newest iOS it is set up for
set -eu

xcrun simctl list devices available | awk -v wanted="${1:-}" '
    /^-- / { section++ }
    /^ +iPhone/ {
        name = $0
        sub(/^ +/, "", name)
        sub(/ \([0-9A-F-]+\) \(.*$/, "", name)
        if (wanted != "" && name != wanted) next
        match($0, /[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+-[0-9A-F]+/)
        id = substr($0, RSTART, RLENGTH)
        # Sections are sorted by version, so the last one that has a match wins.
        if (section != chosenSection) { chosen = id; chosenSection = section }
        if (wanted == "" && /\(Booted\)/) booted = id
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
