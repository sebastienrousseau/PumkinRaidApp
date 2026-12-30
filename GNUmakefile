# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# The Unix contract, for the Linux game. The Apple apps are installed by Xcode
# and the App Store tools, not by make.
PREFIX ?= /usr/local
DESTDIR ?=
SHARE = $(DESTDIR)$(PREFIX)/share
RESOURCES = Sources/PumkinRaidApp/Resources
LINUX_BUILD = Platforms/Linux/.build/release

include Makefile

.DEFAULT_GOAL := all
.PHONY: all install uninstall

all: linux
	$(LINUX_BUILD)/pumkin-raid --help > $(LINUX_BUILD)/pumkin-raid.help
	python3 pkg/man.py $(LINUX_BUILD)/pumkin-raid.help $(LINUX_BUILD)

# The game looks for its resources under /usr/share and /usr/local/share.
install:
	install -d "$(DESTDIR)$(PREFIX)/bin" "$(SHARE)/applications" "$(SHARE)/man/man6" \
	  "$(SHARE)/bash-completion/completions" "$(SHARE)/pumkin-raid/Resources"
	install -m 0755 $(LINUX_BUILD)/pumkin-raid "$(DESTDIR)$(PREFIX)/bin/pumkin-raid"
	install -m 0644 pkg/pumkin-raid.desktop "$(SHARE)/applications/pumkin-raid.desktop"
	install -m 0644 $(LINUX_BUILD)/pumkin-raid.6 "$(SHARE)/man/man6/pumkin-raid.6"
	install -m 0644 $(LINUX_BUILD)/pumkin-raid.bash "$(SHARE)/bash-completion/completions/pumkin-raid"
	cp -R $(RESOURCES)/Images $(RESOURCES)/Audio $(RESOURCES)/Fonts "$(SHARE)/pumkin-raid/Resources/"

uninstall:
	rm -f "$(DESTDIR)$(PREFIX)/bin/pumkin-raid" "$(SHARE)/applications/pumkin-raid.desktop" \
	  "$(SHARE)/man/man6/pumkin-raid.6" "$(SHARE)/bash-completion/completions/pumkin-raid"
	rm -rf "$(SHARE)/pumkin-raid"
