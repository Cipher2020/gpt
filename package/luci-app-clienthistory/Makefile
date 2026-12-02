include $(TOPDIR)/rules.mk

LUCI_TITLE:=Online client history
LUCI_DEPENDS:=+luci-base +rpcd-mod-ucode +ucode-mod-ubus +ip-full
LUCI_PKGARCH:=all

define Package/luci-app-clienthistory/postinst
#!/bin/sh
if [ -n "$${IPKG_INSTROOT}" ]; then
	chmod 0755 "$${IPKG_INSTROOT}/etc/init.d/clienthistory"
	mkdir -p "$${IPKG_INSTROOT}/etc/rc.d"
	ln -sf ../init.d/clienthistory "$${IPKG_INSTROOT}/etc/rc.d/S99clienthistory"
else
	chmod 0755 /etc/init.d/clienthistory
	/etc/init.d/clienthistory enable
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload 2>/dev/null
	/etc/init.d/clienthistory start
fi
exit 0
endef

include $(TOPDIR)/feeds/luci/luci.mk

# SPDX-License-Identifier: GPL-2.0-or-later
