APP_NAME = Twisky
BUNDLE_ID = com.twisky.app
VERSION = 0.1.0
BUILD_NUMBER = 1
IDENTITY = -

SWIFT = swift
BUILD_DIR = .build
APP_BUNDLE = $(BUILD_DIR)/$(APP_NAME).app
BIN_DIR = $(APP_BUNDLE)/Contents/MacOS
RES_DIR = $(APP_BUNDLE)/Contents/Resources
FRAME_DIR = $(APP_BUNDLE)/Contents/Frameworks
PLUGINS_DIR = $(APP_BUNDLE)/Contents/PlugIns

.PHONY: all build app sign run clean help

all: build app sign

build:
	$(SWIFT) build -c release --product $(APP_NAME)
	$(SWIFT) build -c release --product TwiskyCmd

app: build
	@echo "Assembling $(APP_NAME).app..."
	@rm -rf "$(APP_BUNDLE)"
	@mkdir -p "$(BIN_DIR)" "$(RES_DIR)" "$(FRAME_DIR)" "$(PLUGINS_DIR)"
	@BIN_PATH=$$($(SWIFT) build -c release --show-bin-path)/$(APP_NAME); \
	cp "$$BIN_PATH" "$(BIN_DIR)/$(APP_NAME)"
	@BIN_PATH=$$($(SWIFT) build -c release --show-bin-path)/TwiskyCmd; \
	cp "$$BIN_PATH" "$(BIN_DIR)/TwiskyCmd"
	@scripts/build-app.sh "$(APP_BUNDLE)" "$(APP_NAME)" "$(BUNDLE_ID)" "$(VERSION)" "$(BUILD_NUMBER)"

sign: app
	@echo "Signing with identity: $(IDENTITY)"
	@codesign --force --deep --sign "$(IDENTITY)" \
		--options runtime \
		--timestamp \
		"$(APP_BUNDLE)" 2>/dev/null || true
	@codesign --verify --deep --strict --verbose=2 "$(APP_BUNDLE)" 2>/dev/null || \
		echo "(ad-hoc verification may have warnings)"

run: sign
	@echo "Launching $(APP_NAME)..."
	@killall $(APP_NAME) 2>/dev/null || true
	@open "$(APP_BUNDLE)"

release: build
	@scripts/build-release.sh "$(VERSION)" "$(BUILD_NUMBER)"

clean:
	rm -rf $(BUILD_DIR)
	$(SWIFT) package clean

help:
	@echo "Targets:"
	@echo "  make build   - Compile Swift packages"
	@echo "  make app     - Build + assemble .app bundle"
	@echo "  make sign    - Build + assemble + codesign"
	@echo "  make run     - Build + sign + launch"
	@echo "  make release - Build + package for distribution"
	@echo "  make clean   - Remove build artifacts"
