CC      ?= gcc
CFLAGS  ?= -O2 -Wall
PKGS     = gtk+-2.0
SBINDIR  = /usr/sbin
BINNAME  = vpower
DESKTOP  = Easy-laptop-power-manager.desktop

# Staging directory for packaging. In EasyOS the program is built in the
# devx container but must run in the main system (root rights do not carry
# over from devx), so "make install" does NOT install into the running
# system. It stages the files under $(PKGDIR) in their final layout,
# ready for dir2pet:
#
#   make            # build in devx
#   make install    # stage into ./easyos-laptop-powermanager-0.4
#   dir2pet easyos-laptop-powermanager-0.4
#
# Then install the .pet in the main EasyOS system and test there.
# To install directly into a running system instead, use:
#   make install DESTDIR=/
PKGDIR  ?= easyos-laptop-powermanager-0.4
DESTDIR ?= $(PKGDIR)

vpower: vpower.c engine.h
	$(CC) $(CFLAGS) -o $@ vpower.c `pkg-config --cflags --libs $(PKGS)`
	strip $@

engine.h: vpower-engine.sh gen-engine.sh
	sh ./gen-engine.sh

test: engine.h tests/test-epp.c tests/test-engine-epp.sh
	$(CC) $(CFLAGS) -o tests/test-epp tests/test-epp.c `pkg-config --cflags --libs $(PKGS)`
	./tests/test-epp
	sh ./tests/test-engine-epp.sh
	bash -n ./vpower-engine.sh

install: vpower
	install -d $(DESTDIR)$(SBINDIR) $(DESTDIR)/usr/share/applications $(DESTDIR)/usr/share/pixmaps $(DESTDIR)/usr/share/easy-laptop-power-manager
	install -m 755 vpower $(DESTDIR)$(SBINDIR)/$(BINNAME)
	install -m 644 $(DESKTOP) $(DESTDIR)/usr/share/applications/$(DESKTOP)
	install -m 644 vpower-gauge.png $(DESTDIR)/usr/share/pixmaps/vpower-gauge.png
	install -m 644 vpower-gauge.svg $(DESTDIR)/usr/share/pixmaps/vpower-gauge.svg
	install -m 755 start_cpu_freq $(DESTDIR)/usr/share/easy-laptop-power-manager/start_cpu_freq
	@echo "Staged in $(DESTDIR) - make a package with:"
	@echo "  dir2pet $(DESTDIR)"

# Convenience: stage and run dir2pet in one go (dir2pet is interactive).
pet: install
	dir2pet $(DESTDIR)

uninstall:
	rm -f $(DESTDIR)$(SBINDIR)/$(BINNAME)
	rm -f $(DESTDIR)/usr/share/applications/$(DESKTOP)
	rm -f $(DESTDIR)/usr/share/pixmaps/vpower-gauge.png
	rm -f $(DESTDIR)/usr/share/pixmaps/vpower-gauge.svg
	rm -f $(DESTDIR)/usr/share/easy-laptop-power-manager/start_cpu_freq

clean:
	rm -f vpower engine.h tests/test-epp
	rm -rf $(PKGDIR)

.PHONY: install uninstall clean test pet
