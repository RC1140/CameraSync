APP_NAME = CameraControl
BUILD_DIR = .build
RELEASE_DIR = $(BUILD_DIR)/release
DEBUG_DIR = $(BUILD_DIR)/debug
APP_BUNDLE = $(APP_NAME).app
INSTALL_DIR = /Applications
INFO_PLIST = Sources/CameraControl/Info.plist
APP_ICON  = Sources/CameraControl/AppIcon.icns

.PHONY: all build release run run-release bundle bundle-debug open install uninstall clean icon-cache

all: build

build:
	swift build

release:
	swift build -c release

bundle-debug: build
	mkdir -p $(APP_BUNDLE)/Contents/MacOS
	mkdir -p $(APP_BUNDLE)/Contents/Resources
	cp $(DEBUG_DIR)/$(APP_NAME) $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
	cp $(INFO_PLIST) $(APP_BUNDLE)/Contents/Info.plist
	cp $(APP_ICON) $(APP_BUNDLE)/Contents/Resources/AppIcon.icns
	touch $(APP_BUNDLE)

bundle: release
	mkdir -p $(APP_BUNDLE)/Contents/MacOS
	mkdir -p $(APP_BUNDLE)/Contents/Resources
	cp $(RELEASE_DIR)/$(APP_NAME) $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
	cp $(INFO_PLIST) $(APP_BUNDLE)/Contents/Info.plist
	cp $(APP_ICON) $(APP_BUNDLE)/Contents/Resources/AppIcon.icns
	touch $(APP_BUNDLE)

icon-cache:
	sudo rm -rf /Library/Caches/com.apple.iconservices.store
	killall Dock

run: bundle-debug
	open -F $(APP_BUNDLE)

run-release: bundle
	open -F $(APP_BUNDLE)

open: bundle
	open -F $(APP_BUNDLE)

install: bundle
	cp -r $(APP_BUNDLE) $(INSTALL_DIR)/$(APP_BUNDLE)
	@echo "Installed to $(INSTALL_DIR)/$(APP_BUNDLE)"

uninstall:
	rm -rf $(INSTALL_DIR)/$(APP_BUNDLE)
	@echo "Removed $(INSTALL_DIR)/$(APP_BUNDLE)"

clean:
	rm -rf $(BUILD_DIR) $(APP_BUNDLE)
