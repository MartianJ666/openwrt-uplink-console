include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-uplink-console
PKG_VERSION:=0.1.0
PKG_RELEASE:=1
PKG_LICENSE:=MIT
PKG_LICENSE_FILES:=LICENSE

include $(INCLUDE_DIR)/package.mk

UPLINK_CONSOLE_SOURCE_DIR ?= $(CURDIR)

define Package/luci-app-uplink-console
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=OpenWrt Uplink Console
  DEPENDS:=+luci-base +wisp-uplink
  PKGARCH:=all
endef

define Package/luci-app-uplink-console/description
 LuCI interface for managing an optional Wi-Fi station uplink through
 openwrt-wisp-uplink.
endef

define Package/luci-app-uplink-console/conffiles
/etc/config/uplink_console
endef

define Build/Compile
endef

define Package/luci-app-uplink-console/install
	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/controller $(1)/usr/lib/lua/luci/view/uplink-console
	$(INSTALL_DIR) $(1)/www/luci-static/resources/uplink-console $(1)/etc/config $(1)/usr/share/licenses/luci-app-uplink-console
	$(INSTALL_DATA) $(UPLINK_CONSOLE_SOURCE_DIR)/root/usr/lib/lua/luci/controller/uplink_console.lua $(1)/usr/lib/lua/luci/controller/uplink_console.lua
	$(INSTALL_DATA) $(UPLINK_CONSOLE_SOURCE_DIR)/root/usr/lib/lua/luci/view/uplink-console/index.htm $(1)/usr/lib/lua/luci/view/uplink-console/index.htm
	$(INSTALL_DATA) $(UPLINK_CONSOLE_SOURCE_DIR)/web/app.js $(UPLINK_CONSOLE_SOURCE_DIR)/web/app.css $(1)/www/luci-static/resources/uplink-console/
	$(INSTALL_DATA) $(UPLINK_CONSOLE_SOURCE_DIR)/root/etc/config/uplink_console $(1)/etc/config/uplink_console
	$(INSTALL_DATA) $(UPLINK_CONSOLE_SOURCE_DIR)/LICENSE $(1)/usr/share/licenses/luci-app-uplink-console/LICENSE
endef

$(eval $(call BuildPackage,luci-app-uplink-console))
