include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-terminal-manager
PKG_VERSION:=1.1.0
PKG_RELEASE:=1
PKGARCH:=all

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-terminal-manager
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=Terminal Manager (Full)
  DEPENDS:=+lua +libubox-lua +libubus-lua +luci-base +rpcd +luci-lib-jsonc
endef

define Package/luci-app-terminal-manager/description
  Full LAN terminal monitor with off/basic/full collection modes, online history, Wi-Fi details and optional nlbwmon traffic.
endef

define Build/Compile
endef

define Package/luci-app-terminal-manager/install
	$(INSTALL_DIR) $(1)/usr/libexec
	$(INSTALL_BIN) ./root/usr/libexec/terminal-managerd.lua $(1)/usr/libexec/terminal-managerd.lua
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./root/etc/init.d/terminal-manager $(1)/etc/init.d/terminal-manager
	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./root/etc/config/terminal-manager $(1)/etc/config/terminal-manager
	$(INSTALL_DIR) $(1)/usr/share/rpcd/acl.d
	$(INSTALL_DATA) ./root/usr/share/rpcd/acl.d/luci-app-terminal-manager.json $(1)/usr/share/rpcd/acl.d/luci-app-terminal-manager.json
	$(INSTALL_DIR) $(1)/usr/share/luci/menu.d
	$(INSTALL_DATA) ./root/usr/share/luci/menu.d/luci-app-terminal-manager.json $(1)/usr/share/luci/menu.d/luci-app-terminal-manager.json
	$(INSTALL_DIR) $(1)/www/luci-static/resources/view/terminal-manager
	$(INSTALL_DATA) ./root/www/luci-static/resources/view/terminal-manager/main.js $(1)/www/luci-static/resources/view/terminal-manager/main.js
endef

$(eval $(call BuildPackage,luci-app-terminal-manager))
