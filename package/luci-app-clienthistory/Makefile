include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-clienthistory
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-or-later

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-clienthistory
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=Online client history
  DEPENDS:=+luci-base +rpcd-mod-ucode +ucode-mod-ubus +ip-full
  PKGARCH:=all
endef

define Package/luci-app-clienthistory/description
  LuCI client list with persistent online/offline timestamps and device labels.
endef

define Package/luci-app-clienthistory/install
	$(INSTALL_DIR) $(1)/usr/share/rpcd/ucode
	$(INSTALL_DATA) ./root/usr/share/rpcd/ucode/luci.clienthistory $(1)/usr/share/rpcd/ucode/

	$(INSTALL_DIR) $(1)/usr/share/rpcd/acl.d
	$(INSTALL_DATA) ./root/usr/share/rpcd/acl.d/luci-app-clienthistory.json $(1)/usr/share/rpcd/acl.d/

	$(INSTALL_DIR) $(1)/usr/share/luci/menu.d
	$(INSTALL_DATA) ./root/usr/share/luci/menu.d/luci-app-clienthistory.json $(1)/usr/share/luci/menu.d/

	$(INSTALL_DIR) $(1)/www/luci-static/resources/view
	$(INSTALL_DATA) ./htdocs/luci-static/resources/view/clienthistory.js $(1)/www/luci-static/resources/view/

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./root/etc/init.d/clienthistory $(1)/etc/init.d/clienthistory
	$(INSTALL_DIR) $(1)/etc/rc.d
	ln -sf ../init.d/clienthistory $(1)/etc/rc.d/S99clienthistory
endef

define Package/luci-app-clienthistory/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload 2>/dev/null
	/etc/init.d/clienthistory start
}
exit 0
endef

$(eval $(call BuildPackage,luci-app-clienthistory))
