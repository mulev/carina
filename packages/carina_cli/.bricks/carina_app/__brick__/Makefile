SHELL := /bin/bash

# Release builds for {{{display_name}}}.
#
#   make ios dev        make ios prod
#   make android dev    make android prod
#   make build-number   the number the next build would carry
#   make install-hooks  point git at .githooks
#
# API keys, if this app ever needs any, are loaded from
# dart_defines.<env>.json — gitignored, and skipped when the file is absent.
#
# The build number is derived, never stored: scripts/build_number.sh counts
# commits, so no file is written during a build. `$(shell …)` discards exit
# status, which is why the strict check that refuses a dirty prod build runs
# as a recipe line, where make honours it.

.PHONY: all ios android dev prod install-hooks build-number

ENV := $(filter dev prod, $(MAKECMDGOALS))

BUILD_NAME   := $(shell awk '/^version:/ {split($$2, v, "+"); print v[1]}' pubspec.yaml)
BUILD_NUMBER := $(shell scripts/build_number.sh)
VERSION      := $(BUILD_NAME).$(BUILD_NUMBER)
ARCHIVE_DIR  := builds
DEFINES      := dart_defines.$(ENV).json

# The product flavor every build names, empty for an app that declares none.
# An app with an integration rig declares `prod` and `fixtures`, and Gradle
# emits no flavorless variant once it does — so the store build has to name
# the flavor that excludes the test fixtures.
FLAVOR       :={{#integration_tests}} prod{{/integration_tests}}
FLAVOR_FLAG  := $(if $(FLAVOR),--flavor $(FLAVOR),)
BUNDLE_DIR   := $(if $(FLAVOR),$(FLAVOR)Release,release)
BUNDLE_FILE  := app$(if $(FLAVOR),-$(FLAVOR),)-release.aab

define check-env
$(if $(ENV),,$(error Specify env: make $(1) dev  or  make $(1) prod))
endef

# Present only when the app declares defines; an absent file is not an error.
define defines-flag
$(if $(wildcard $(DEFINES)),--dart-define-from-file=$(DEFINES),)
endef

ios:
	$(call check-env,ios)
ifeq ($(ENV),prod)
	@scripts/build_number.sh --strict >/dev/null
endif
	flutter clean
	flutter pub get
	cd ios && pod install
	flutter build ipa --build-number=$(BUILD_NUMBER) $(FLAVOR_FLAG) $(call defines-flag)
	@mkdir -p $(ARCHIVE_DIR)
	@cp build/ios/ipa/*.ipa $(ARCHIVE_DIR)/{{{app_name}}}-$(VERSION)-ios-$(ENV).ipa
	@echo "Archived → $(ARCHIVE_DIR)/{{{app_name}}}-$(VERSION)-ios-$(ENV).ipa"

android:
	$(call check-env,android)
ifeq ($(ENV),prod)
	@scripts/build_number.sh --strict >/dev/null
endif
	flutter clean
	flutter pub get
	flutter build appbundle --build-number=$(BUILD_NUMBER) $(FLAVOR_FLAG) $(call defines-flag)
	@mkdir -p $(ARCHIVE_DIR)
	@cp build/app/outputs/bundle/$(BUNDLE_DIR)/$(BUNDLE_FILE) \
		$(ARCHIVE_DIR)/{{{app_name}}}-$(VERSION)-android-$(ENV).aab
	@echo "Archived → $(ARCHIVE_DIR)/{{{app_name}}}-$(VERSION)-android-$(ENV).aab"

all:
	$(call check-env,all)
	@$(MAKE) --no-print-directory ios $(ENV)
	@$(MAKE) --no-print-directory android $(ENV)

build-number:
	@echo $(BUILD_NUMBER)

install-hooks:
	git config core.hooksPath .githooks
	@echo "Hooks installed."

dev prod:
	@:
