SHELL := /bin/bash

PROJECT_FILE := PrettyShot.xcodeproj
PROJECT_SPEC := project.yml
DERIVED_DATA_PATH := .derivedData
CONFIGURATION := Debug

IOS_SCHEME := PrettyShotApp
IOS_APP_NAME := PrettyShot
IOS_BUNDLE_ID := com.prettyshot.app

MAC_SCHEME := PrettyShotMac
MAC_APP_NAME := PrettyShot
MAC_BUNDLE_ID := com.prettyshot.mac
MAC_INSTALL_PATH := /Applications/$(MAC_APP_NAME).app

DEVICE_ID ?=
DEVELOPMENT_TEAM ?= ZY92V7S3F6

SPARKLE_BIN := .build/artifacts/sparkle/Sparkle/bin
RELEASE_DIR := build/releases
GITHUB_REPO := MaxMa04/PrettyShot
WEBSITE_APPCAST_PATH := /Users/maxmannstein/Coding/PersonalWebsite/public/apps/prettyshot
EXPORT_OPTIONS_MAC := build/ExportOptionsMac.plist

APPLE_KEY_ID ?= $(shell python3 -c "import json; print(json.load(open('$(HOME)/.max_dev_config.json'))['apple_key_id'])" 2>/dev/null)
APPLE_ISSUER_ID ?= $(shell python3 -c "import json; print(json.load(open('$(HOME)/.max_dev_config.json'))['apple_issuer_id'])" 2>/dev/null)
APPLE_KEY_PATH ?= $(shell python3 -c "import json; print(json.load(open('$(HOME)/.max_dev_config.json'))['apple_key_path'])" 2>/dev/null)

.PHONY: bootstrap gen doctor test dev dev-mac dev-ios-device release-mac publish-mac clean

bootstrap:
	@command -v xcodebuild >/dev/null || { echo "error: xcodebuild not found"; exit 1; }
	@command -v swift >/dev/null || { echo "error: swift not found"; exit 1; }
	@command -v xcodegen >/dev/null || { \
		echo "error: xcodegen is required"; \
		echo "Install via Homebrew: brew install xcodegen"; \
		exit 1; \
	}
	@echo "bootstrap ok"

gen: bootstrap
	@xcodegen generate --spec "$(PROJECT_SPEC)"

doctor:
	@echo "Xcode: $$(xcodebuild -version | tr '\n' ' ' )"
	@echo "Swift: $$(swift --version | head -n 1)"
	@echo "xcodegen: $$(command -v xcodegen || echo 'not installed')"
	@echo "---- iPhone Simulators ----"
	@xcrun simctl list devices available | awk '/-- iOS/{os=$$0} /iPhone/ {print os " -> " $$0}'
	@echo "---- Connected iPhones ----"
	@xcrun xctrace list devices | awk '/^iPhone/ && $$0 !~ /Simulator/ {print $$0}'

test: gen
	@swift test
	@xcodebuild -project "$(PROJECT_FILE)" -scheme "$(MAC_SCHEME)" -destination "platform=macOS" -derivedDataPath "$(DERIVED_DATA_PATH)" build
	@xcodebuild -project "$(PROJECT_FILE)" -scheme "$(IOS_SCHEME)" -destination "generic/platform=iOS Simulator" -derivedDataPath "$(DERIVED_DATA_PATH)" build

dev-mac: gen
	@xcodebuild -project "$(PROJECT_FILE)" -scheme "$(MAC_SCHEME)" -configuration "$(CONFIGURATION)" -destination "platform=macOS" -derivedDataPath "$(DERIVED_DATA_PATH)" build
	@APP_PATH="$(DERIVED_DATA_PATH)/Build/Products/$(CONFIGURATION)/$(MAC_APP_NAME).app"; \
	if [[ ! -d "$$APP_PATH" ]]; then \
		echo "error: app not found at $$APP_PATH"; \
		exit 1; \
	fi; \
	if pgrep -x "$(MAC_APP_NAME)" >/dev/null 2>&1; then \
		osascript -e 'tell application id "$(MAC_BUNDLE_ID)" to quit' >/dev/null 2>&1 || true; \
		pkill -x "$(MAC_APP_NAME)" >/dev/null 2>&1 || true; \
		sleep 0.5; \
	fi; \
	rm -rf "$(MAC_INSTALL_PATH)"; \
	ditto "$$APP_PATH" "$(MAC_INSTALL_PATH)"; \
	open "$(MAC_INSTALL_PATH)"

dev: dev-ios-device

dev-ios-device: gen
	@set -e; \
	SELECTED_DEVICE_ID="$(DEVICE_ID)"; \
	if [[ -z "$$SELECTED_DEVICE_ID" ]]; then \
		SELECTED_DEVICE_ID="$$(xcodebuild -project "$(PROJECT_FILE)" -scheme "$(IOS_SCHEME)" -showdestinations 2>/dev/null | awk '\
			/platform:iOS,/ && $$0 !~ /placeholder/ { \
				if (match($$0, /id:[^,}]+/)) { \
					id = substr($$0, RSTART + 3, RLENGTH - 3); \
					gsub(/[[:space:]]/, "", id); \
					print id; \
					exit; \
				} \
			} \
		')"; \
	fi; \
	if [[ -z "$$SELECTED_DEVICE_ID" ]]; then \
		echo "error: no connected iPhone device found (or pass DEVICE_ID=<UDID>)"; \
		exit 1; \
	fi; \
	echo "Using device $$SELECTED_DEVICE_ID"; \
	xcodebuild -project "$(PROJECT_FILE)" -scheme "$(IOS_SCHEME)" -configuration "$(CONFIGURATION)" -destination "id=$$SELECTED_DEVICE_ID" -derivedDataPath "$(DERIVED_DATA_PATH)" DEVELOPMENT_TEAM="$(DEVELOPMENT_TEAM)" -allowProvisioningUpdates -allowProvisioningDeviceRegistration build; \
	APP_PATH="$(DERIVED_DATA_PATH)/Build/Products/$(CONFIGURATION)-iphoneos/$(IOS_APP_NAME).app"; \
	if [[ ! -d "$$APP_PATH" ]]; then \
		echo "error: app not found at $$APP_PATH"; \
		exit 1; \
	fi; \
	xcrun devicectl device install app --device "$$SELECTED_DEVICE_ID" "$$APP_PATH"; \
	xcrun devicectl device process launch --device "$$SELECTED_DEVICE_ID" "$(IOS_BUNDLE_ID)"

release-mac: gen
	@mkdir -p "$(RELEASE_DIR)"
	xcodebuild archive \
		-project "$(PROJECT_FILE)" \
		-scheme "$(MAC_SCHEME)" \
		-configuration Release \
		-destination "platform=macOS" \
		-archivePath build/PrettyShotMac.xcarchive \
		DEVELOPMENT_TEAM="$(DEVELOPMENT_TEAM)"
	xcodebuild -exportArchive \
		-archivePath build/PrettyShotMac.xcarchive \
		-exportPath build/export-mac \
		-exportOptionsPlist "$(EXPORT_OPTIONS_MAC)"
	@set -e; \
	VERSION=$$(defaults read "$$(pwd)/build/export-mac/$(MAC_APP_NAME).app/Contents/Info" CFBundleShortVersionString); \
	rm -rf build/dmg-staging && mkdir -p build/dmg-staging; \
	cp -R "build/export-mac/$(MAC_APP_NAME).app" build/dmg-staging/PrettyShot.app; \
	ln -s /Applications build/dmg-staging/Applications; \
	hdiutil create -volname "PrettyShot" -srcfolder build/dmg-staging -ov -format UDZO "$(RELEASE_DIR)/PrettyShot.dmg"; \
	echo "Created $(RELEASE_DIR)/PrettyShot.dmg (v$$VERSION)"; \
	echo ""; \
	echo "Notarizing..."; \
	xcrun notarytool submit "$(RELEASE_DIR)/PrettyShot.dmg" \
		--key "$(APPLE_KEY_PATH)" \
		--key-id "$(APPLE_KEY_ID)" \
		--issuer "$(APPLE_ISSUER_ID)" \
		--wait; \
	xcrun stapler staple "$(RELEASE_DIR)/PrettyShot.dmg"; \
	echo "Notarization complete."

publish-mac:
	@set -e; \
	DMG="$(RELEASE_DIR)/PrettyShot.dmg"; \
	if [[ ! -f "$$DMG" ]]; then \
		echo "error: no DMG found at $$DMG. Run 'make release-mac' first."; \
		exit 1; \
	fi; \
	VERSION=$$(defaults read "$$(pwd)/build/export-mac/$(MAC_APP_NAME).app/Contents/Info" CFBundleShortVersionString); \
	TAG="v$$VERSION"; \
	echo "Publishing PrettyShot $$VERSION..."; \
	echo ""; \
	SIGNATURE=$$($(SPARKLE_BIN)/sign_update "$$DMG" 2>&1); \
	ED_SIGNATURE=$$(echo "$$SIGNATURE" | grep 'sparkle:edSignature=' | sed 's/.*sparkle:edSignature="\([^"]*\)".*/\1/'); \
	FILE_LENGTH=$$(echo "$$SIGNATURE" | grep 'length=' | sed 's/.*length="\([^"]*\)".*/\1/'); \
	DOWNLOAD_URL="https://github.com/$(GITHUB_REPO)/releases/download/$$TAG/PrettyShot.dmg"; \
	PUB_DATE=$$(date -R); \
	echo "  Version: $$VERSION"; \
	echo "  Tag: $$TAG"; \
	echo "  URL: $$DOWNLOAD_URL"; \
	echo ""; \
	APPCAST_FILE="$(WEBSITE_APPCAST_PATH)/appcast.xml"; \
	mkdir -p "$(WEBSITE_APPCAST_PATH)"; \
	printf '<?xml version="1.0" encoding="utf-8"?>\n<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" xmlns:dc="http://purl.org/dc/elements/1.1/">\n  <channel>\n    <title>PrettyShot Updates</title>\n    <link>https://maxmannstein.com/apps/prettyshot/</link>\n    <description>Latest updates for PrettyShot</description>\n    <language>en</language>\n' > "$$APPCAST_FILE.tmp"; \
	if [[ -f "$$APPCAST_FILE" ]]; then \
		grep -o '<item>.*</item>' "$$APPCAST_FILE" 2>/dev/null | grep -v "sparkle:version=\"$$VERSION\"" >> "$$APPCAST_FILE.tmp" || true; \
	fi; \
	printf '    <item>\n      <title>Version %s</title>\n      <pubDate>%s</pubDate>\n      <sparkle:version>%s</sparkle:version>\n      <sparkle:shortVersionString>%s</sparkle:shortVersionString>\n      <enclosure url="%s" sparkle:edSignature="%s" length="%s" type="application/octet-stream" />\n    </item>\n' \
		"$$VERSION" "$$PUB_DATE" "$$VERSION" "$$VERSION" "$$DOWNLOAD_URL" "$$ED_SIGNATURE" "$$FILE_LENGTH" >> "$$APPCAST_FILE.tmp"; \
	printf '  </channel>\n</rss>\n' >> "$$APPCAST_FILE.tmp"; \
	mv "$$APPCAST_FILE.tmp" "$$APPCAST_FILE"; \
	echo "Appcast updated at $$APPCAST_FILE"; \
	echo ""; \
	gh release create "$$TAG" "$$DMG" \
		--repo "$(GITHUB_REPO)" \
		--title "PrettyShot $$VERSION" \
		--generate-notes; \
	echo ""; \
	echo "Done! GitHub Release $$TAG created."; \
	echo "Remember to deploy your website to publish the appcast."

clean:
	@rm -rf "$(DERIVED_DATA_PATH)"
	@rm -rf "$(PROJECT_FILE)"
