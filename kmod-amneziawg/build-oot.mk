# Out-of-Tree Build Configuration
# This file is included when WireGuard is not found in kernel tree

AWG_SOURCE_SHORT:=4569c4c
AWG_SOURCE_BASENAME:=amneziawg-$(AWG_SOURCE_SHORT)

ifneq ($(CONFIG_USE_APK),)
PKG_VERSION:=3.1~$(AWG_SOURCE_SHORT)
else
PKG_VERSION:=3.1-$(AWG_SOURCE_SHORT)
endif
PKG_RELEASE:=2

PKG_SOURCE:=$(AWG_SOURCE_BASENAME).tar.gz

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/amnezia-vpn/amneziawg-linux-kernel-module.git
PKG_SOURCE_VERSION:=4569c4c67f3a57414969260cafbbd04694fbaae0

PKG_SOURCE_SUBDIR:=amneziawg-linux-kernel-module-$(AWG_SOURCE_BASENAME)
PKG_BUILD_DIR:=$(KERNEL_BUILD_DIR)/$(PKG_SOURCE_SUBDIR)
AWG_BUILD_DIR:=$(PKG_BUILD_DIR)/src

# Extra compiler flags for out-of-tree build
AWG_EXTRA_CFLAGS:=
AWG_EXTRA_MAKE_FLAGS:=CONFIG_GL_FORCE_OUT_CRYPTO=y CONFIG_GL_FORCE_NOT_OUT_CRYPTO=n
# AWG_EXTRA_CFLAGS+=-Wno-error=stringop-overread
# Include package.mk here for out-of-tree build
include $(INCLUDE_DIR)/package.mk

# Build/Prepare: unpack source and apply compat patches

MEDIATEK_MT798X_TARGETS := $(CONFIG_TARGET_mediatek_mt7981) \
                           $(CONFIG_TARGET_mediatek_mt7986) \
                           $(CONFIG_TARGET_mediatek_mt7987) \
                           $(CONFIG_TARGET_mediatek_mt7988) \
                           $(CONFIG_TARGET_ramips_mt7621) \
                           $(CONFIG_TARGET_mediatek_filogic)
QUECTEL_RG650V_TARGETS := $(CONFIG_TARGET_sdx75)
QUECTEL_RG228QD_TARGETS := $(CONFIG_TARGET_qmb415)
ifneq ($(filter y,$(MEDIATEK_MT798X_TARGETS) $(QUECTEL_RG650V_TARGETS) $(QUECTEL_RG228QD_TARGETS)),)
  AWG_EXTRA_MAKE_FLAGS:=CONFIG_GL_FORCE_OUT_CRYPTO=n CONFIG_GL_FORCE_NOT_OUT_CRYPTO=y
  AWG_EXTRA_CFLAGS:=-DGL_NOT_COMPAT_OLD_IP_TUNNEL_IF -DGL_FORCE_NOT_COMPAT_SIMD -DGL_FORCE_NOT_USE_ZINC_CRYPTO
endif

ifneq ($(filter y,$(CONFIG_TARGET_ipq52xx) $(CONFIG_TARGET_ipq96xx)),)
  # QSDK 6.6 provides the native kernel crypto interfaces.
  AWG_EXTRA_MAKE_FLAGS:=CONFIG_GL_FORCE_OUT_CRYPTO=n CONFIG_GL_FORCE_NOT_OUT_CRYPTO=y
  AWG_EXTRA_CFLAGS+=-DGL_FORCE_NOT_USE_ZINC_CRYPTO
endif

ifeq ($(CONFIG_TARGET_ipq53xx),y)
  # The in-tree WireGuard backport provides these tunnel and dst-cache helpers.
  ifneq ($(WG_IN_TREE_DIR),)
    AWG_EXTRA_CFLAGS+=-DGL_NOT_COMPAT_OLD_IP_TUNNEL_IF -DGL_NOT_COMPAT_DST_CACHE_RESET_NOW
  endif
endif

define Build/Prepare
	$(call Build/Prepare/Default)
	@echo "[amneziawg-OOT] Applying compat patches"
	mkdir -p $(PKG_BUILD_DIR)/patches
	$(CP) -rvf $(CURDIR)/compat-patches/*.patch $(PKG_BUILD_DIR)/patches/ 2>/dev/null || true
	cd "$(PKG_BUILD_DIR)" && \
	ls patches/*.patch | xargs -n1 basename | sort -V > patches/series && \
	QUILT_PATCHES=patches quilt push -a || true;
endef
