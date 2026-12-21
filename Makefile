VERSION ?= 0.1.0

# The newest Command Line Tools SDK can't expand SwiftUI's macros without Xcode; use 26.5 where it's installed.
SDK_26_5 := /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
ifneq ($(wildcard $(SDK_26_5)),)
export SDKROOT := $(SDK_26_5)
endif

.PHONY: build test app run release

build:
	swift build

test:
	swift test

app:
	Scripts/make-app.sh "$(VERSION)"

run: app
	open dist/Knobby.app

release:
	Scripts/release.sh "$(VERSION)"
