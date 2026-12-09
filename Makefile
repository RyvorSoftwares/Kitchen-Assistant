ARCHS = armv7
TARGET = iphone:clang:9.3:9.0
THEOS_PACKAGE_SCHEME =
include $(THEOS)/makefiles/common.mk
APPLICATION_NAME = KitchenAssistant
LIK_MODULES = Core
include vendor/Legacy-iOS-Kit/kit.mk
KitchenAssistant_FILES = main.m KitchenModel.m $(LIK_FILES)
KitchenAssistant_FRAMEWORKS = UIKit Foundation MediaPlayer AudioToolbox QuartzCore
KitchenAssistant_CFLAGS = $(LIK_CFLAGS) -marm -fno-optimize-sibling-calls
# Avoid the legacy ld64 identical-code folding pass on ARMv7.
KitchenAssistant_LDFLAGS = -lc++ -Wl,-no_deduplicate
KitchenAssistant_INSTALL_PATH = /Applications
include $(THEOS_MAKE_PATH)/application.mk
