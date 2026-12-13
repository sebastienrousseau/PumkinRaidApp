# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
PREFIX ?= /usr/local
DESTDIR ?=

include Makefile

.PHONY: all install uninstall

all:
	$(SWIFT) build -c release

install: all
	@echo "No default binary install target configured for this Swift package; adjust PREFIX=$(PREFIX) DESTDIR=$(DESTDIR) as needed."

uninstall:
	@echo "Nothing to uninstall."
