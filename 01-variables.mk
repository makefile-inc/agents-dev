# Copyright 2026
# license that can be found in the LICENSE file.

__AI_SUBMODULE = 

__INC_MK_AI_ROOT_DIR_SLASH := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
__INC_MK_AI_ROOT_DIR := $(__INC_MK_AI_ROOT_DIR_SLASH:/=)

ifdef AI_AGENTS_IN_SUBMODULE
	__INC_MK_AI_ROOT_DIR = $(AI_AGENTS_IN_SUBMODULE)
	__AI_SUBMODULE = $(AI_AGENTS_IN_SUBMODULE)
endif

__AI_SETTINGS_FILE ?= $(CURDIR)/.ai-agents.yaml
__AGENTS_BASES_FILE ?= $(__INC_MK_AI_ROOT_DIR)/.agents-bases.yaml

__DEV_CONTAINER_DIR ?= $(CURDIR)/.devcontainer
__AGENTS_DIR ?= $(CURDIR)/.agents
__SKILLS_DEST_DIR ?= $(__AGENTS_DIR)/skills
__SKILLS_SRC_DIR ?= $(__INC_MK_AI_ROOT_DIR)/skills
__DEV_CONTAINERS_ROOT_DIR ?= $(__INC_MK_AI_ROOT_DIR)/dev-containers
__FINAL_IMAGES_DIR ?= $(__DEV_CONTAINERS_ROOT_DIR)/final
__DEV_CONTAINERS_ENVS_EXAMPLE_FILE ?= $(__DEV_CONTAINERS_ROOT_DIR)/example.env

__AI_FORBIDDEN_BASE_SUITS ?= external skills-docs

__EXTERNAL_SKILLS_DIR ?= $(__SKILLS_SRC_DIR)/external
__EXTERNAL_REPOS_STAT_FILE ?= $(__EXTERNAL_SKILLS_DIR)/.repos.stat.yaml
__EXTERNAL_REPOS_FILE ?= $(__EXTERNAL_SKILLS_DIR)/repos.yaml
__AI_TMP_DIR ?= $(CURDIR)/.tmp-ai-sync

__FINAL_IMAGES_DESCRIPTION_BASENAME = description.yaml

__CLINE_RULES_DIR = $(CURDIR)/.clinerules
