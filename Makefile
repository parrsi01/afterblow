# Shortcuts for the terminal and for coding agents. Everything also works from Xcode.
#
# Nothing is built inside this folder: it may be synced by iCloud Drive, which would
# upload every build and can break code signing.

BUILD ?= $(HOME)/Library/Caches/Afterblow
# Uses Xcode even if the command line tools are the active developer directory.
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer

XCODEBUILD = xcodebuild -project Afterblow.xcodeproj -scheme Afterblow -derivedDataPath "$(BUILD)/xcode"
APP = $(BUILD)/xcode/Build/Products/Debug-iphonesimulator/Afterblow.app
SWIFT_TEST = swift test --package-path Packages/AfterblowKit --scratch-path "$(BUILD)/package"
# The reports and pictures below draw or play a lot, so they run optimised.
FAST = -c release -Xswiftc -enable-testing

.PHONY: help run test test-sim test-ui check balance sprites film clean

help: ## Show this list
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "make %-10s %s\n", $$1, $$2 }' Makefile
	@echo 'Options: DEVICE="iPhone 17" picks a simulator, ARGS="-unlockAll -watch" launch arguments'

run: ## Build, install and start the game on an iPhone simulator
	@device=$$(Scripts/simulator.sh "$(DEVICE)") && \
	$(XCODEBUILD) -destination "id=$$device" -quiet build && \
	{ xcrun simctl boot "$$device" 2>/dev/null || true; } && \
	{ open -b com.apple.dt.Devices 2>/dev/null || open -a Simulator; } && \
	xcrun simctl install "$$device" "$(APP)" && \
	xcrun simctl launch --terminate-running-process "$$device" \
		"$$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$(APP)/Info.plist")" $(ARGS)

test: ## Rules, data, store, sound and art tests. No simulator, takes seconds
	$(SWIFT_TEST)

test-sim: ## The same tests on an iPhone simulator, as Product > Test does in Xcode
	@device=$$(Scripts/simulator.sh "$(DEVICE)") && $(XCODEBUILD) -destination "id=$$device" -quiet test && echo "All tests passed"

test-ui: ## Only the tests that play the game on a simulator. Pictures go to Screenshots/
	@device=$$(Scripts/simulator.sh "$(DEVICE)") && \
	$(XCODEBUILD) -destination "id=$$device" -only-testing:AfterblowUITests -quiet test && echo "All tests passed"

check: ## Compile the release build for a real iPhone, without signing it
	$(XCODEBUILD) -configuration Release -destination 'generic/platform=iOS' -quiet build CODE_SIGNING_ALLOWED=NO

balance: ## Every fighter against every other, both sides played by the computer
	AFTERBLOW_REPORT=1 SEEDS=$(or $(SEEDS),1) SKILL=$(or $(SKILL),2) $(SWIFT_TEST) $(FAST) --filter balanceReport

sprites: ## Write sprite sheets as .rgba files; Tools/topng.py makes PNGs of them
	AFTERBLOW_PREVIEW="$(BUILD)/sprites" WHO=$(or $(WHO),juno) $(SWIFT_TEST) $(FAST) --filter preview
	@echo "python3 Tools/topng.py $(BUILD)/sprites 3   # needs numpy and Pillow"

film: ## Make a video of a fight: FILM=Tools/films/one-health.json. Needs ffmpeg, numpy and OpenCV
	python3 Tools/film.py $(or $(FILM),Tools/films/one-health.json) $(ARGS)

clean: ## Delete everything that was built
	rm -rf "$(BUILD)"
