BIN := sinty-accountsd
PREFIX ?= /usr
FOUNDATION ?= foundation
OUT ?= build
FOUNDATIONC ?= foundationc
SCRATCH ?= $(CURDIR)/.test

.PHONY: all build test check install clean

all: build

build:
	$(FOUNDATION) build . -o $(OUT)

test:
	rm -rf $(SCRATCH) && mkdir -p $(SCRATCH)
	TMPDIR=$(SCRATCH) $(FOUNDATION) test .
	rm -rf $(SCRATCH)

check:
	$(FOUNDATIONC) format --check core && $(FOUNDATIONC) lint core
	$(FOUNDATIONC) format --check sinty-accountsd && $(FOUNDATIONC) lint sinty-accountsd

install: build
	install -Dm755 $(OUT)/$(BIN) $(DESTDIR)$(PREFIX)/libexec/$(BIN)
	install -Dm644 packaging/org.freedesktop.Accounts.conf $(DESTDIR)$(PREFIX)/share/dbus-1/system.d/org.freedesktop.Accounts.conf
	install -Dm644 packaging/org.freedesktop.Accounts.service $(DESTDIR)$(PREFIX)/share/dbus-1/system-services/org.freedesktop.Accounts.service
	install -Dm644 packaging/sinty-accounts.service $(DESTDIR)$(PREFIX)/lib/systemd/system/sinty-accounts.service

clean:
	rm -rf $(OUT) $(SCRATCH)
