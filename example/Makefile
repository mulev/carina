SHELL := /bin/bash

# Release builds for Carina Garden.
#
#   make ios dev        make ios prod
#   make android dev    make android prod
#   make build-number   the number the next build would carry
#   make install-hooks  point git at .githooks
#
# Store builds name the `prod` flavor — see README.md. That is a different axis
# from the `dev`/`prod` env below: `make android dev` still builds `prod`.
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
	flutter build ipa --flavor prod --build-number=$(BUILD_NUMBER) $(call defines-flag)
	@mkdir -p $(ARCHIVE_DIR)
	@cp build/ios/ipa/*.ipa $(ARCHIVE_DIR)/carina_example-$(VERSION)-ios-$(ENV).ipa
	@echo "Archived → $(ARCHIVE_DIR)/carina_example-$(VERSION)-ios-$(ENV).ipa"

android:
	$(call check-env,android)
ifeq ($(ENV),prod)
	@scripts/build_number.sh --strict >/dev/null
endif
	flutter clean
	flutter pub get
	flutter build appbundle --flavor prod --build-number=$(BUILD_NUMBER) $(call defines-flag)
	@mkdir -p $(ARCHIVE_DIR)
	@cp build/app/outputs/bundle/prodRelease/app-prod-release.aab \
		$(ARCHIVE_DIR)/carina_example-$(VERSION)-android-$(ENV).aab
	@echo "Archived → $(ARCHIVE_DIR)/carina_example-$(VERSION)-android-$(ENV).aab"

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
