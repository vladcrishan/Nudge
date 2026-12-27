.PHONY: build test run-app run install

build:
	xcodebuild -scheme "Nudge" build SYMROOT=$(PWD)/build \
		CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

run-app:
	open "./build/Debug/Nudge Dev.app"

test:
	xcodebuild test \
		-project "Nudge.xcodeproj" \
		-scheme "Nudge" \
		-destination "platform=macOS" \
		-only-testing:NudgeTests \
		-enableCodeCoverage NO \
		CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

run: build run-app

INSTALL_DIR ?= /Applications

# Release build, ad-hoc signed, copied to $(INSTALL_DIR) and relaunched.
install:
	xcodebuild -scheme "Nudge" -configuration Release build SYMROOT=$(PWD)/build \
		CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO
	codesign --force --deep --sign - ./build/Release/Nudge.app
	pkill -x Nudge || true
	rm -rf "$(INSTALL_DIR)/Nudge.app"
	ditto ./build/Release/Nudge.app "$(INSTALL_DIR)/Nudge.app"
	open "$(INSTALL_DIR)/Nudge.app"
