# Copyright 2026
# license that can be found in the LICENSE file.

__INC_MK_AI_ROOT_DIR_SLASH := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
__INC_MK_AI_ROOT_DIR := $(__INC_MK_AI_ROOT_DIR_SLASH:/=)

__AI_SETTINGS_FILE = $(CURDIR)/.ai-agents.yaml
__AGENTS_BASES_FILE = $(__INC_MK_AI_ROOT_DIR)/.agents-bases.yaml

__DEV_CONTAINER_DIR = $(CURDIR)/.devcontainer
__AGENTS_DIR = $(CURDIR)/.agents
__SKILLS_DEST_DIR = $(__AGENTS_DIR)/skills
__SKILLS_SRC_DIR = $(__INC_MK_AI_ROOT_DIR)/skills
__DEV_CONTAINERS_ROOT_DIR = $(__INC_MK_AI_ROOT_DIR)/dev-containers
__FINAL_IMAGES_DIR = $(__DEV_CONTAINERS_ROOT_DIR)/final
__DEV_CONTAINERS_ENVS_EXAMPLE_DIR = $(__DEV_CONTAINERS_ROOT_DIR)/example.env

define INCLUDE_AGENTS
${INCLUDE_YAML_UTILS} \
${INCLUDE_SPLIT} \
${INCLUDE_FS_CONSUME} \
function sync_dev_container() { \
	local dev_container="$$1"; \
	local base="$${2:-}"; \
	if [[ "$$dev_container" == "" || "$$dev_container" == "null" ]]; then \
		echo_info "dev container for base '$$base' not set. Skip"; \
		return 0; \
	fi; \
	local final_dir="$(__FINAL_IMAGES_DIR)/$${dev_container}"; \
	if [ ! -d "$$final_dir" ]; then \
		echo_error "Final image dir for dev container '$$dev_container' not found or not dir"; \
		return 1; \
	fi; \
	local dev_container_json_name="devcontainer.json"; \
	local dev_container_json="$${final_dir}/settings/$${dev_container_json_name}"; \
	if [ ! -f "$$dev_container_json" ]; then \
		echo_error "$${dev_container_json_name} not found or not file for '$$dev_container'"; \
		return 1; \
	fi; \
	local dest_dir="$(__DEV_CONTAINER_DIR)"; \
	local json_dest="$${dest_dir}/$${dev_container_json_name}"; \
	if ! cp "$$dev_container_json" "$$json_dest"; then \
		echo_error "cannot copy $${dev_container_json_name} from '$$dev_container_json' to '$dest_dir' for '$$dev_container'"; \
		return 1; \
	fi; \
	local tags_file="$(__FINAL_IMAGES_DIR)/tags.yaml"; \
	local target_tag=""; \
	if ! target_tag="$$(yaml_extract_val_from_file "$$tags_file" "$$dev_container")"; then \
		echo_error "extract target tag for '$$dev_container'"; \
		return 1; \
	fi; \
	if [[ "$$target_tag" == "" || "$$target_tag" == "null" ]]; then \
		echo_error "cannot found target tag for '$$dev_container'"; \
		return 1; \
	fi; \
	target_tag="$$(trim_spaces "$$target_tag")"; \
	if ! yaml_set_key_in_file "$$json_dest" "$$target_tag"; then \
		echo_error "cannot set target tag for '$$dev_container' in file '$$json_dest'"; \
		return 1; \
	fi; \
	local dot_env="$${dest_dir}/.env";
	if [ ! -f "$$dot_env" ]; then \
		local envs_example="$(__DEV_CONTAINERS_ENVS_EXAMPLE_DIR)"; \
		if ! cp "$$envs_example" "$$dot_env"; then \
			echo_warn ".env example for dev container '$$dev_container' not copy. Skipped"; \
		fi; \
	fi; \
	echo_info "dev container synced!"; \
	return 0; \
}; \
function sync_skills() { \
	local skills_arr_name="$$1"; \
	local -n __skills_arr="$$skills_arr_name"; \
	function __consume_current_skills() { \
		local skill_dir="$$1";
		local dest_dict_name="$$2";
		local real=""; \
		if real="$$(realpath "$$skill_dir")"; then \
			echo_error "Cannot get real path for skill '$$skill_dir'"; \
			return 1; \
		fi; \
		if [ ! -d "$$real" ]; then \
			return 254; \
		fi; \
		if [ ! -f "$${real}/SKILL.md" ]; then \
			return 254; \
		fi; \
		local -n __dst_cur_skills="$$dest_dict_name"; \
		__dst_cur_skills["$$real"]="$$skill_dir"; \
		return 0; \
	}; \
	local -A skills_paths_for_copy=(); \
	for sn_root in "$${__skills_arr[@]}"; do \
		local sn_root_dir="$(__SKILLS_SRC_DIR)/$${sn_root}"; \
		if [ ! -d "$$sn_root_dir" ]; then \
			echo_error "Skills suit '$$sn_root' not found"; \
			return 1; \
		fi; \
		local -A skill_suit_skills=(); \
		if ! foreach_dir_by_glob "$$sn_root_dir" "*" "__consume_current_skills" "skill_suit_skills"; then \
			echo_error "Cannot extract skills suit skills for '$$sn_root'"; \
			return 1; \
		fi; \
		if [[ "$${#skill_suit_skills[@]}" == 0 ]]; then \
			echo_error "Skills suit '$$sn_root' is empty"; \
			return 1; \
		fi; \
		for sn_src in "$${!skill_suit_skills[@]}"; do \
			local sn_name="$${skill_suit_skills[$sn_src]}"; \
			skills_paths_for_copy["$sn_src"]="$(__SKILLS_DEST_DIR)/$${sn_name}"; \
		done; \
	done;
	if [[ "$${#skills_paths_for_copy[@]}" == 0 ]]; then \
		echo_error "Not found skills for sync"; \
		return 1; \
	fi; \
	local -A cur_skills=(); \
	local dest_dir="$(__SKILLS_DEST_DIR)"; \
	if ! foreach_dir_by_glob "$$dest_dir" "*" __consume_current_skills "cur_skills"; then \
		echo_error "cannot consume current skills paths"; \
		return 1; \
	fi; \
	local -a for_delete=(); \
	for c in "$${!cur_skills[@]}"; do; \
		if ! [ -v "skills_paths_for_copy[$$c]" ]; then \
			for_delete+=("$$c"); \
		fi; \
	done; \
	for src in "$${!skills_paths_for_copy[@]}"; do; \
		if ! [ -v "skills_paths_for_copy[$$src]" ]; then \
			for_delete+=("$$src"); \
		fi; \
		local dst="$${skills_paths_for_copy[$src]}"; \
		echo_info "Sync skill from '$$src' to '$$dst'"; \
		if ! cp "$$src" "$$dst"; then \
			echo_error "cannot copy skill from '$$src' to '$$dst'"; \
			return 1; \
		fi; \
	done; \
	for s_rm in "$${for_delete[@]}"; do; \
		if [ ! -d "$$s_rm" ]; then \
			echo_warn "Skill for delete '$$s_rm' is not dir. Skip"; \
			continue; \
		fi; \
		echo_warn "Found skill for delete '$$s_rm'"; \
		if ! rm -rf "$$s_rm"; then \
			echo_warn "Cannot remove skill '$$s_rm'"; \
		fi; \
	done; \
	echo_info "Skills synced!"; \
	return 0; \
};
endef

##@ AI agents. Dev-containers

.devcontainer:
	@mkdir -p "$(__DEV_CONTAINER_DIR)"

.agents/skills:
	@mkdir -p "$(__SKILLS_DEST_DIR)"

ai/dev-containers/sync: .devcontainer .agents/skills ## Sync dev container in project
	@${INCLUDE_AGENTS} \
	sett_file="$(__AI_SETTINGS_FILE)"; \
	if [ ! -f "$$sett_file" ]; then \
		exit_with_err "Settings file '$$sett_file' not found. Cannot init/sync agents files"; \
	fi; \
	if ! yaml_check_valid_file "$$sett_file"; then \
		exit_with_err "Settings file '$$sett_file' is invalid yaml. Cannot init/sync agents files"; \
	fi; \
	base=""; \
	if ! base="$$(yaml_extract_val_from_file "$$sett_file" "base")"; then
		exit_with_err "Cannot extract base for settings file '$$sett_file'. Cannot init/sync agents files"; \
	fi; \
	base="$$(trim_spaces "$$base")"; \
	dev_container=""; \
	declare -a base_skills=(); \
	if [[ "$$base" != "null" ]]; then \
		agents_bases_file="$(__AGENTS_BASES_FILE)"; \
		if ! dev_container="$$(yaml_extract_val_from_file "$$agents_bases_file" "[$$base].dev_container")"; then \
			exit_with_err "Cannot extract dev image for base '$$base'. Cannot init/sync agents files"; \
		fi; \
		if ! yaml_extract_array_from_file "$$agents_bases_file" "[$$base].skills" "base_skills"; then \
			exit_with_err "Cannot extract skills for base '$$base'. Cannot init/sync agents files"; \
		fi; \
	fi; \
	declare -a all_skills=(); \
	if ! yaml_extract_array_from_file "$$sett_file" "custom_skills" "all_skills"; then \
		exit_with_err "Cannot extract custom skills'. Cannot init/sync agents files"; \
	fi; \
	for s_base in "$${base_skills[@]}"; do \
		all_skills+=("$$s_base"); \
	done; \
	if ! sync_dev_container "$$dev_container" "$$base"; then \
		exit_with_err "Cannot init/sync dev container"; \
	fi; \
	if ! sync_skills "all_skills"; then \
		exit_with_err "Cannot init/sync dev container"; \
	fi; \
	echo_info "AI agents settings synced!"; \
	if [[ "$$dev_container" != "" && "$$dev_container" != "null" ]]; then \
		echo_info "Set envs in '$(__DEV_CONTAINER_DIR)/.env' for running dev container"; \
		echo_info "and run dev container"; \
	fi; \
	