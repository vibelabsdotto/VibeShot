SHELL := /bin/bash

PROJECT_FILE := PrettyShot.xcodeproj
PROJECT_SPEC := project.yml
DERIVED_DATA_PATH := .derivedData
CONFIGURATION := Debug

IOS_SCHEME := PrettyShotApp
IOS_APP_NAME := PrettyShot
IOS_BUNDLE_ID := com.prettyshot.app

MAC_SCHEME := PrettyShotMac
MAC_APP_NAME := PrettyShotMac

SIMULATOR_NAME ?= iPhone 17 Pro
DEVICE_ID ?=
DEVELOPMENT_TEAM ?= ZY92V7S3F6

.PHONY: bootstrap gen doctor test dev dev-mac dev-ios-sim dev-ios-device clean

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
	open "$$APP_PATH"

dev: dev-ios-device

dev-ios-sim: gen
	@set -e; \
	SIM_ID="$$(xcrun simctl list devices available | awk -v name="$(SIMULATOR_NAME)" '\
		$$0 ~ name { \
			n = split($$0, parts, "[()]"); \
			for (i = 1; i <= n; i++) { \
				if (parts[i] ~ /^[0-9A-F-]+$$/ && length(parts[i]) >= 30) { \
					print parts[i]; \
					exit; \
				} \
			} \
		} \
	')"; \
	if [[ -z "$$SIM_ID" ]]; then \
		SIM_ID="$$(xcrun simctl list devices available | awk '\
			/iPhone/ { \
				n = split($$0, parts, "[()]"); \
				for (i = 1; i <= n; i++) { \
					if (parts[i] ~ /^[0-9A-F-]+$$/ && length(parts[i]) >= 30) { \
						print parts[i]; \
						exit; \
					} \
				} \
			} \
		')"; \
	fi; \
	if [[ -z "$$SIM_ID" ]]; then \
		echo "error: no available iPhone simulator found"; \
		exit 1; \
	fi; \
	echo "Using simulator $$SIM_ID"; \
	xcrun simctl boot "$$SIM_ID" >/dev/null 2>&1 || true; \
	open -a Simulator --args -CurrentDeviceUDID "$$SIM_ID"; \
	xcodebuild -project "$(PROJECT_FILE)" -scheme "$(IOS_SCHEME)" -configuration "$(CONFIGURATION)" -destination "id=$$SIM_ID" -derivedDataPath "$(DERIVED_DATA_PATH)" build; \
	APP_PATH="$(DERIVED_DATA_PATH)/Build/Products/$(CONFIGURATION)-iphonesimulator/$(IOS_APP_NAME).app"; \
	if [[ ! -d "$$APP_PATH" ]]; then \
		echo "error: app not found at $$APP_PATH"; \
		exit 1; \
	fi; \
	xcrun simctl install "$$SIM_ID" "$$APP_PATH"; \
	xcrun simctl launch "$$SIM_ID" "$(IOS_BUNDLE_ID)"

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

clean:
	@rm -rf "$(DERIVED_DATA_PATH)"
	@rm -rf "$(PROJECT_FILE)"
