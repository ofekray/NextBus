APP    := NextBus
BUNDLE := $(APP).app
BINARY := $(BUNDLE)/Contents/MacOS/$(APP)
ARCH   := $(shell uname -m)

SOURCES := \
	NextBus/NextBusApp.swift \
	NextBus/AppDelegate.swift \
	NextBus/Models/BusModels.swift \
	NextBus/Services/ConfigStore.swift \
	NextBus/Services/APIService.swift \
	NextBus/Services/MonitorService.swift \
	NextBus/Views/MenuBarView.swift \
	NextBus/Views/ArrivalsView.swift \
	NextBus/Views/SettingsView.swift

SWIFTFLAGS := \
	-framework AppKit \
	-framework SwiftUI \
	-framework UserNotifications \
	-target $(ARCH)-apple-macos13.0

.PHONY: build run clean deploy

build:
	@mkdir -p $(BUNDLE)/Contents/MacOS $(BUNDLE)/Contents/Resources
	cp NextBus/Resources/Info.plist $(BUNDLE)/Contents/Info.plist
	swiftc $(SWIFTFLAGS) $(SOURCES) -o $(BINARY)
	codesign --sign - --force $(BUNDLE)

run: build
	open $(BUNDLE)

deploy: build
	rm -rf /Applications/$(BUNDLE)
	cp -r $(BUNDLE) /Applications/$(BUNDLE)
	@echo "Deployed to /Applications/$(BUNDLE)"

clean:
	rm -rf $(BUNDLE)
