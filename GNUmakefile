# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
PREFIX ?= /usr/local
DESTDIR ?=

.PHONY: all test install uninstall clean

all:
	swift build -c release

test:
	swift test

install: all
	@echo "No default binary install target configured for this Swift package; adjust PREFIX=$(PREFIX) DESTDIR=$(DESTDIR) as needed."

uninstall:
	@echo "Nothing to uninstall."

clean:
	swift package clean
