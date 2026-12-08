__INC_MK_AI_ROOT_DIR_INC_SLASH := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
__INC_MK_AI_ROOT_INC_DIR := $(__INC_MK_AI_ROOT_DIR_INC_SLASH:/=)

include $(__INC_MK_AI_ROOT_INC_DIR)/makefile-common/*.mk
include $(__INC_MK_AI_ROOT_INC_DIR)/01-variables.mk
include $(__INC_MK_AI_ROOT_INC_DIR)/ai.mk
