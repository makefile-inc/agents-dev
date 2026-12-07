# Copyright 2026
# license that can be found in the LICENSE file.

__INC_MK_AI_ROOT_DIR_SLASH := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
__INC_MK_AI_ROOT_DIR := $(__INC_MK_AI_ROOT_DIR_SLASH:/=)

__AI_SETTINGS_FILE ?= $(CURDIR)/.ai-agents.yaml
__AGENTS_BASES_FILE ?= $(__INC_MK_AI_ROOT_DIR)/.agents-bases.yaml

__DEV_CONTAINER_DIR ?= $(CURDIR)/.devcontainer
__AGENTS_DIR ?= $(CURDIR)/.agents
__SKILLS_DEST_DIR ?= $(__AGENTS_DIR)/skills
__SKILLS_SRC_DIR ?= $(__INC_MK_AI_ROOT_DIR)/skills
__DEV_CONTAINERS_ROOT_DIR ?= $(__INC_MK_AI_ROOT_DIR)/dev-containers
__FINAL_IMAGES_DIR ?= $(__DEV_CONTAINERS_ROOT_DIR)/final
__DEV_CONTAINERS_ENVS_EXAMPLE_FILE ?= $(__DEV_CONTAINERS_ROOT_DIR)/example.env

__AI_FORBIDDEN_BASE_SUITS ?= external

define INCLUDE_AGENTS
${INCLUDE_ECHO} \
${INCLUDE_YAML_UTILS} \
${INCLUDE_SPLIT} \
${INCLUDE_FS_CONSUME} \
function __ai_settings_validate_file() { \
	local sett_file="$$1"; \
	if [ -z "$$sett_file" ]; then \
		echo_error "Settings file is empty"; \
		return 1; \
	fi; \
	if [ ! -f "$$sett_file" ]; then \
		echo_error "Settings file '$$sett_file' not found."; \
		return 1; \
	fi; \
	if ! yaml_check_valid_file "$$sett_file"; then \
		echo_error "Settings file '$$sett_file' is invalid yaml."; \
		return 1; \
	fi; \
	return 0; \
}; \
function __print_ai_sync_success() { \
	echo_info "AI $${1:-} synced!"; \
	if [ -f "$(__DEV_CONTAINER_DIR)/.env" ]; then \
		echo_info "Set envs in '$(__DEV_CONTAINER_DIR)/.env' for running dev container"; \
		echo_info "and run dev container"; \
	fi; \
}; \
function __consume_skill_dir() { \
	local skill_dir="$$1"; \
	local dest_dict_name="$$2"; \
	local allowed_root="$${3:-}"; \
	local real=""; \
	if ! real="$$(realpath "$$skill_dir")"; then \
		echo_error "Cannot get real path for skill '$$skill_dir'"; \
		return 1; \
	fi; \
	if [ ! -d "$$real" ] || [ ! -f "$${real}/SKILL.md" ]; then \
		return 254; \
	fi; \
	if [ -n "$$allowed_root" ] && [[ "$$real" != "$${allowed_root}/"* ]]; then \
		echo_error "Skill path '$$skill_dir' resolves to '$$real', which is outside allowed root '$$allowed_root'"; \
		return 1; \
	fi; \
	local skill_name=""; \
	skill_name="$$(basename "$$real")"; \
	local -n __dst_cur_skills="$$dest_dict_name"; \
	__dst_cur_skills["$$skill_name"]="$$real"; \
	return 0; \
}; \
function __collect_all_managed_skill_names() { \
	local src_root="$$1"; \
	local dest_dict_name="$$2"; \
	local -n __dst_managed="$$dest_dict_name"; \
	local skill_md=""; \
	while IFS= read -r -d '' skill_md; do \
		local skill_dir=""; \
		skill_dir="$$(dirname "$$skill_md")"; \
		local skill_name=""; \
		skill_name="$$(basename "$$skill_dir")"; \
		__dst_managed["$$skill_name"]=1; \
	done < <($(FIND_BIN) "$$src_root" -mindepth 2 -maxdepth 5 \( -type f -o -type l \) -name "SKILL.md" -print0); \
	return 0; \
}; \
function ai_settings_extract_suit_name() { \
	local sett_file="$$1"; \
	if ! __ai_settings_validate_file "$$sett_file"; then \
		return 1; \
	fi; \
	local base=""; \
	if ! base="$$(yaml_extract_val_from_file "$$sett_file" "suit")"; then \
		echo_error "Cannot extract base suit name for settings file '$$sett_file'"; \
		return 1; \
	fi; \
	if [[ "$$base" == "null" ]]; then \
		base=""; \
	fi; \
	echo -n "$$(trim_spaces "$$base")"; \
	return 0; \
}; \
function ai_validate_base_skill_name() { \
	local skill_entry="$$1"; \
	if [ -z "$$skill_entry" ]; then \
		echo_error "Base skill name cannot be empty"; \
		return 1; \
	fi; \
	if [[ "$$skill_entry" == *"/"* ]]; then \
		echo_error "Base skill '$$skill_entry' cannot contain '/'"; \
		return 1; \
	fi; \
	local forbidden=""; \
	for forbidden in $(__AI_FORBIDDEN_BASE_SUITS); do \
		if [[ "$$skill_entry" == "$$forbidden" ]]; then \
			echo_error "Base skill '$$skill_entry' is forbidden in base configuration"; \
			return 1; \
		fi; \
	done; \
	return 0; \
}; \
function ai_validate_custom_skill_path() { \
	local skill_entry="$$1"; \
	if [ -z "$$skill_entry" ]; then \
		echo_error "Custom skill path cannot be empty"; \
		return 1; \
	fi; \
	if [[ "$$skill_entry" == /* || "$$skill_entry" == *".."* ]]; then \
		echo_error "Custom skill path '$$skill_entry' must be relative without '..'"; \
		return 1; \
	fi; \
	return 0; \
}; \
function ai_sync_dev_container() { \
	local dev_container="$$1"; \
	local base="$${2:-}"; \
	if [[ "$$dev_container" == "" || "$$dev_container" == "null" ]]; then \
		echo_warn "dev container not set. Skip"; \
		echo_warn "If you need remove dev container, please remove manually from '$(__DEV_CONTAINER_DIR)'"; \
		echo_warn "or use target ai/cleanup/dev-container"; \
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
		echo_error "cannot copy $${dev_container_json_name} from '$$dev_container_json' to '$$dest_dir' for '$$dev_container'"; \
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
	if ! AS_JSON=true yaml_set_key_in_file "$$json_dest" "image" "$$target_tag"; then \
		echo_error "cannot set target tag for '$$dev_container' in file '$$json_dest'"; \
		return 1; \
	fi; \
	local dot_env="$${dest_dir}/.env"; \
	if [ ! -f "$$dot_env" ]; then \
		local envs_example="$(__DEV_CONTAINERS_ENVS_EXAMPLE_FILE)"; \
		if ! cp "$$envs_example" "$$dot_env"; then \
			echo_warn ".env example for dev container '$$dev_container' not copied. Skipped"; \
		fi; \
	fi; \
	echo_info "dev container synced!"; \
	return 0; \
}; \
function ai_sync_skills() { \
	local skills_arr_name="$$1"; \
	local skills_source_dir="$$2"; \
	local skills_dest_dir="$$3"; \
	local -n __skills_arr="$$skills_arr_name"; \
	if [[ "$${#__skills_arr[@]}" == "0" ]]; then \
		echo_warn "Skills names is empty. Skip sync skills"; \
		echo_warn "If you need remove skills, please remove manually from '$(__SKILLS_DEST_DIR)'"; \
		echo_warn "or use target ai/cleanup/skills"; \
		return 0; \
	fi; \
	if [ -z "$$skills_source_dir" ]; then \
		echo_error "Skills source dir not passed as second arg"; \
		return 1; \
	fi; \
	if [ -z "$$skills_dest_dir" ]; then \
		echo_error "Skills destination dir not passed as third arg"; \
		return 1; \
	fi; \
	local real_src_root=""; \
	if ! real_src_root="$$(realpath "$$skills_source_dir")"; then \
		echo_error "Cannot resolve real path for skills source dir '$$skills_source_dir'"; \
		return 1; \
	fi; \
	local -A skills_to_sync=(); \
	local sn_root=""; \
	for sn_root in "$${__skills_arr[@]}"; do \
		local sn_root_dir="$${skills_source_dir}/$${sn_root}"; \
		if [ ! -d "$$sn_root_dir" ]; then \
			echo_error "Skills path '$$sn_root' not found"; \
			return 1; \
		fi; \
		local -A skill_suit_skills=(); \
		if [ -f "$${sn_root_dir}/SKILL.md" ]; then \
			if ! __consume_skill_dir "$$sn_root_dir" "skill_suit_skills" "$$real_src_root"; then \
				echo_error "Cannot consume single skill '$$sn_root'"; \
				return 1; \
			fi; \
		else \
			if ! NO_WARN=true foreach_dir_by_glob "$$sn_root_dir" "*" "__consume_skill_dir" "skill_suit_skills" "$$real_src_root"; then \
				echo_error "Cannot extract skills suit skills for '$$sn_root'"; \
				return 1; \
			fi; \
		fi; \
		if [[ "$${#skill_suit_skills[@]}" == 0 ]]; then \
			echo_error "Skills suit '$$sn_root' is empty"; \
			return 1; \
		fi; \
		local sn_name=""; \
		for sn_name in "$${!skill_suit_skills[@]}"; do \
			skills_to_sync["$$sn_name"]="$${skill_suit_skills[$$sn_name]}"; \
		done; \
	done; \
	if [[ "$${#skills_to_sync[@]}" == 0 ]]; then \
		echo_error "Not found skills for sync"; \
		return 1; \
	fi; \
	local -A managed_skills=(); \
	if ! __collect_all_managed_skill_names "$$real_src_root" "managed_skills"; then \
		echo_error "Cannot collect managed skills index"; \
		return 1; \
	fi; \
	local -A cur_skills=(); \
	if ! NO_WARN=true foreach_dir_by_glob "$$skills_dest_dir" "*" "__consume_skill_dir" "cur_skills"; then \
		echo_error "cannot consume current skills paths"; \
		return 1; \
	fi; \
	local cur_name=""; \
	for cur_name in "$${!cur_skills[@]}"; do \
		if [ ! -v "skills_to_sync[$$cur_name]" ]; then \
			local s_rm="$${cur_skills[$$cur_name]}"; \
			if [ ! -v "managed_skills[$$cur_name]" ]; then \
				echo_info "Keep unmanaged local skill '$$cur_name' at '$$s_rm'"; \
				continue; \
			fi; \
			echo_warn "Found obsolete managed skill for delete '$$s_rm'"; \
			if ! rm -rf "$$s_rm"; then \
				echo_warn "Cannot remove skill '$$s_rm'"; \
			fi; \
		fi; \
	done; \
	local sync_name=""; \
	for sync_name in "$${!skills_to_sync[@]}"; do \
		local src="$${skills_to_sync[$$sync_name]}"; \
		local dst="$${skills_dest_dir}/$${sync_name}"; \
		echo_info "Sync skill '$$sync_name' from '$$src' to '$$dst'"; \
		rm -rf "$$dst"; \
		if ! cp -rL "$$src" "$$dst"; then \
			echo_error "cannot copy skill from '$$src' to '$$dst'"; \
			return 1; \
		fi; \
	done; \
	echo_info "Skills synced!"; \
	return 0; \
};
endef

##@ AI agents. Dev container

.devcontainer:
	@mkdir -p "$(__DEV_CONTAINER_DIR)"

ai/sync/dev-container: .devcontainer ## Init/sync agents dev container in project
	@##~ $(CURDIR)/.ai-agents.yaml - this file should prepared
	@${INCLUDE_AGENTS} \
	sett_file="$(__AI_SETTINGS_FILE)"; \
	base=""; \
	if ! base="$$(ai_settings_extract_suit_name "$$sett_file")"; then \
		exit_with_err "Cannot init/sync dev container for agents"; \
	fi; \
	if [ -z "$$base" ]; then \
		echo_warn "Base suit name not found. Skip init/sync dev container for agents"; \
		exit 0; \
	fi; \
	agents_bases_file="$(__AGENTS_BASES_FILE)"; \
	if ! dev_container="$$(yaml_extract_val_from_file "$$agents_bases_file" "[\"$$base\"].dev_container")"; then \
		exit_with_err "Cannot extract dev image for base '$$base'. Cannot init/sync dev container for agents"; \
	fi; \
	if ! ai_sync_dev_container "$$dev_container" "$$base"; then \
		exit_with_err "Cannot init/sync dev container"; \
	fi; \
	__print_ai_sync_success "dev container"

ai/cleanup/dev-container: ## Remove dev container settings from project
	@r_dir="$(__DEV_CONTAINER_DIR)"; \
	if [ ! -d "$$r_dir" ]; then \
		exit 0; \
	fi; \
	rm -rvf "$$r_dir"

##@ AI agents. Agents

.agents/skills:
	@mkdir -p "$(__SKILLS_DEST_DIR)"

ai/sync/skills: .agents/skills ## Init/sync agents skills in project
	@##~ $(CURDIR)/.ai-agents.yaml - this file should prepared
	@${INCLUDE_AGENTS} \
	sett_file="$(__AI_SETTINGS_FILE)"; \
	base=""; \
	if ! base="$$(ai_settings_extract_suit_name "$$sett_file")"; then \
		exit_with_err "Cannot init/sync skills for agents"; \
	fi; \
	declare -a base_skills=(); \
	if [ -n "$$base" ]; then \
		agents_bases_file="$(__AGENTS_BASES_FILE)"; \
		if ! yaml_extract_array_from_file "$$agents_bases_file" "[\"$$base\"].skills" "base_skills"; then \
			exit_with_err "Cannot extract skills for base '$$base'. Cannot init/sync agents files"; \
		fi; \
		for s_base in "$${base_skills[@]}"; do \
			if ! ai_validate_base_skill_name "$$s_base"; then \
				exit_with_err "Invalid base skill configuration for base '$$base'"; \
			fi; \
		done; \
	fi; \
	declare -a custom_skills=(); \
	if ! yaml_extract_array_from_file "$$sett_file" "custom_skills" "custom_skills"; then \
		exit_with_err "Cannot extract custom skills. Cannot init/sync agents files"; \
	fi; \
	declare -a all_skills=(); \
	for s_base in "$${base_skills[@]}"; do \
		all_skills+=("$$s_base"); \
	done; \
	for s_custom in "$${custom_skills[@]}"; do \
		if ! ai_validate_custom_skill_path "$$s_custom"; then \
			exit_with_err "Invalid custom skill configuration"; \
		fi; \
		all_skills+=("$$s_custom"); \
	done; \
	if ! ai_sync_skills "all_skills" "$(__SKILLS_SRC_DIR)" "$(__SKILLS_DEST_DIR)"; then \
		exit_with_err "Cannot init/sync agents files"; \
	fi

ai/cleanup/skills: ## Remove only skills from project
	@r_dir="$(__SKILLS_DEST_DIR)"; \
	if [ ! -d "$$r_dir" ]; then \
		exit 0; \
	fi; \
	rm -rvf "$$r_dir"

ai/sync: ai/sync/dev-container ai/sync/skills ## Init/sync agents skills and dev container in project
	@##~ $(CURDIR)/.ai-agents.yaml - this file should prepared
	@${INCLUDE_AGENTS} \
	__print_ai_sync_success "dev container and skills"

.PHONY: ai/sync/dev-container ai/cleanup/dev-container ai/sync/skills ai/cleanup/skills ai/sync
