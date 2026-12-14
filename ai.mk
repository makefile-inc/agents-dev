# Copyright 2026
# license that can be found in the LICENSE file.

export __AI_AGENTS_IN_SUBMODULE = $(__AI_SUBMODULE)

# INCLUDE_AGENTS - add next sh functions:
#   ai_settings_extract_suit_name - extract base suit name from AI settings YAML file
#     Validates the settings file and extracts the `suit` key value.
#     Prints trimmed suit name to stdout (empty string if `suit` is null or empty).
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to AI settings YAML file
#            Required.
#   ai_validate_base_skill_name - validate base skill suit name
#     Ensures the base skill suit name is non-empty, contains no '/', and is not in the forbidden list.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - base skill suit name
#            Required.
#   ai_validate_custom_skill_path - validate custom skill relative path
#     Ensures the custom skill path is non-empty, relative (no leading '/'), and contains no '..'.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - relative path to custom skill or skill suit
#            Required.
#   ai_sync_dev_container - sync devcontainer.json, description.yaml and .env into project
#     Copies devcontainer.json and description.yaml (if present) for the specified dev container, updates `image` field with the target tag, and initializes `.env` from example if missing.
#     Skips execution with a warning if dev container name is empty or null.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - dev container name
#            Required.
#       $2 - base suit name (used for warning logs)
#            Optional.
#   ai_sync_skills - sync AI skills from source suits/paths into destination directory
#     Copies resolved skill directories (dereferencing symlinks within source root) into destination and removes obsolete managed skills while preserving unmanaged local skills.
#     WARNING! First argument must be the name of an indexed Bash array (passed by nameref); do not call inside a subshell if expecting parent scope side effects.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - name of Bash array variable containing skill suit names or relative paths
#            Required.
#       $2 - path to source skills root directory
#            Required.
#       $3 - path to destination skills directory
#            Required.
#   ai_ls_suits - list available base AI skills suits
#     Prints available skill suit names and their README descriptions to stdout.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to source skills root directory
#            Required.
#   ai_ls_external - list synced external AI skills repositories
#     Prints synced external repositories metadata and usage paths to stdout.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to external repositories YAML config file
#            Required.
#       $2 - path to external repositories sync status YAML file
#            Required.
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
	local desc_yaml_name="$(__FINAL_IMAGES_DESCRIPTION_BASENAME)"; \
	local desc_yaml="$${final_dir}/settings/$${desc_yaml_name}"; \
	local desc_dest="$${dest_dir}/$${desc_yaml_name}"; \
	if [ -f "$$desc_yaml" ]; then \
		if ! cp "$$desc_yaml" "$$desc_dest"; then \
			echo_error "cannot copy $${desc_yaml_name} from '$$desc_yaml' to '$$dest_dir' for '$$dev_container'"; \
			return 1; \
		fi; \
	else \
		rm -f "$$desc_dest"; \
		echo_warn "$${desc_yaml_name} not found for '$$dev_container'. Skip"; \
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
}; \
function ai_ls_suits() { \
	local skills_src_dir="$$1"; \
	if [ -z "$$skills_src_dir" ] || [ ! -d "$$skills_src_dir" ]; then \
		echo_error "Skills source directory '$$skills_src_dir' not found"; \
		return 1; \
	fi; \
	printf 'Base agents skills suits to include to your own repo with .ai-agents.yaml["suit"]\n\n'; \
	local -a forbidden_arr=(); \
	local f_item=""; \
	for f_item in $(__AI_FORBIDDEN_BASE_SUITS); do \
		forbidden_arr+=("$$f_item"); \
	done; \
	local found_any="0"; \
	local suit_path=""; \
	for suit_path in "$${skills_src_dir}"/*; do \
		if [ ! -d "$$suit_path" ]; then \
			continue; \
		fi; \
		local suit_name=""; \
		suit_name="$$(basename "$$suit_path")"; \
		local is_forbidden="0"; \
		for f_item in "$${forbidden_arr[@]}"; do \
			if [[ "$$suit_name" == "$$f_item" ]]; then \
				is_forbidden="1"; \
				break; \
			fi; \
		done; \
		if [[ "$$is_forbidden" == "1" ]]; then \
			continue; \
		fi; \
		found_any="1"; \
		printf '%s\n' "$$suit_name"; \
		local readme_file=""; \
		if [ -f "$${suit_path}/README" ]; then \
			readme_file="$${suit_path}/README"; \
		elif [ -f "$${suit_path}/README.md" ]; then \
			readme_file="$${suit_path}/README.md"; \
		fi; \
		if [ -n "$$readme_file" ] && [ -s "$$readme_file" ]; then \
			local r_line=""; \
			while IFS= read -r r_line || [ -n "$$r_line" ]; do \
				printf '  %s\n' "$$r_line"; \
			done < "$$readme_file"; \
		else \
			printf '  (no README description)\n'; \
		fi; \
		printf '\n'; \
	done; \
	if [[ "$$found_any" == "0" ]]; then \
		echo_warn "No base skill suits found in '$$skills_src_dir'"; \
	fi; \
	return 0; \
}; \
function ai_ls_external() { \
	local repos_file="$$1"; \
	local stat_file="$$2"; \
	if [ -z "$$repos_file" ] || [ ! -f "$$repos_file" ]; then \
		echo_error "External repos config file '$$repos_file' not found"; \
		return 1; \
	fi; \
	if ! yaml_check_valid_file "$$repos_file"; then \
		echo_error "External repos config file '$$repos_file' is invalid yaml"; \
		return 1; \
	fi; \
	if [ -z "$$stat_file" ] || [ ! -f "$$stat_file" ]; then \
		echo_warn "External repos stat file '$$stat_file' not found. Nothing synced yet"; \
		return 0; \
	fi; \
	if ! yaml_check_valid_file "$$stat_file" "true"; then \
		echo_error "External repos stat file '$$stat_file' is invalid yaml"; \
		return 1; \
	fi; \
	printf 'External agents skills to include to your own repo with .ai-agents.yaml["custom_skills"]\n\n'; \
	if [ ! -s "$$stat_file" ]; then \
		echo_warn "External repos stat file '$$stat_file' is empty"; \
		return 0; \
	fi; \
	local -A stat_keys_map=(); \
	if ! CAN_EMPTY_YAML_FILE=true yaml_extract_key_val_from_file "$$stat_file" "stat_keys_map"; then \
		echo_error "Cannot extract keys from '$$stat_file'"; \
		return 1; \
	fi; \
	if [[ "$${#stat_keys_map[@]}" == 0 ]]; then \
		echo_warn "No synced external repositories found in '$$stat_file'"; \
		return 0; \
	fi; \
	local -a sorted_keys=(); \
	local k_item=""; \
	while IFS= read -r k_item; do \
		if [ -n "$$k_item" ]; then \
			sorted_keys+=("$$k_item"); \
		fi; \
	done < <(printf '%s\n' "$${!stat_keys_map[@]}" | LC_ALL=C sort); \
	local repo_key=""; \
	for repo_key in "$${sorted_keys[@]}"; do \
		local kind=""; \
		local desc=""; \
		local url=""; \
		local commit=""; \
		local commit_date=""; \
		local date_sync=""; \
		kind="$$(yaml_extract_val_from_file "$$repos_file" "[\"$$repo_key\"].kind" 2>/dev/null || true)"; \
		desc="$$(yaml_extract_val_from_file "$$repos_file" "[\"$$repo_key\"].descriptions" 2>/dev/null || true)"; \
		url="$$(yaml_extract_val_from_file "$$repos_file" "[\"$$repo_key\"].url" 2>/dev/null || true)"; \
		if ! commit="$$(yaml_extract_val_from_file "$$stat_file" "[\"$$repo_key\"].commit")"; then \
			echo_error "Cannot extract commit for '$$repo_key' from '$$stat_file'"; \
			return 1; \
		fi; \
		if ! commit_date="$$(yaml_extract_val_from_file "$$stat_file" "[\"$$repo_key\"].commit_date")"; then \
			echo_error "Cannot extract commit_date for '$$repo_key' from '$$stat_file'"; \
			return 1; \
		fi; \
		if ! date_sync="$$(yaml_extract_val_from_file "$$stat_file" "[\"$$repo_key\"].sync_date")"; then \
			echo_error "Cannot extract date_sync for '$$repo_key' from '$$stat_file'"; \
			return 1; \
		fi; \
		kind="$$(trim_spaces "$${kind:-unknown}")"; \
		url="$$(trim_spaces "$${url:-unknown}")"; \
		commit="$$(trim_spaces "$$commit")"; \
		commit_date="$$(trim_spaces "$$commit_date")"; \
		date_sync="$$(trim_spaces "$$date_sync")"; \
		printf '%s\n' "$$repo_key"; \
		printf '  Kind: %s\n' "$$kind"; \
		printf '  custom_skills path: external/%s/sub-path-to-dir-with-SKILL.md\n\n' "$$repo_key"; \
		if [ -n "$$desc" ] && [[ "$$desc" != "null" ]]; then \
			local d_line=""; \
			while IFS= read -r d_line || [ -n "$$d_line" ]; do \
				if [ -n "$$d_line" ]; then \
					printf '  %s\n' "$$d_line"; \
				fi; \
			done <<< "$$desc"; \
		fi; \
		printf '\n'; \
		printf '  Source: %s\n' "$$url"; \
		printf '  Commit: %s (%s UTC)\n' "$$commit" "$$commit_date"; \
		printf '  Last sync: %s UTC\n\n' "$$date_sync"; \
	done; \
	return 0; \
}; \
function ai_sync_clinerules() { \
  local skills_dir="$${1:?skills directory is required}"; \
  local rules_dir="$${2:-.clinerules}"; \
  local target_file="$${rules_dir}/agents-dev.md"; \
  mkdir -p "$${rules_dir}"; \
  { \
    printf '%s\n\n' "# Managed by agents-dev (make ai/sync). Do not edit manually."; \
    printf '%s\n' "This repository uses standardized agent skills located in \`$${skills_dir}/\`."; \
    printf '%s\n\n' "Before planning or implementing changes, read the matching \`SKILL.md\` file(s) listed below and strictly follow their workflows and conventions:"; \
    if [ -d "$${skills_dir}" ]; then \
      while IFS= read -r skill_path; do \
        [ -z "$${skill_path}" ] && continue; \
        local in_fm=0 in_desc=0 s_name="" s_desc="" line=""; \
        while IFS= read -r line || [ -n "$${line}" ]; do \
          line="$${line%$$'\r'}"; \
          if [ "$${line}" = "---" ]; then \
            if [ "$${in_fm}" -eq 0 ]; then in_fm=1; continue; else break; fi; \
          fi; \
          [ "$${in_fm}" -eq 0 ] && continue; \
          case "$${line}" in \
            name:*) \
              in_desc=0; \
              s_name="$${line#name:}"; \
              s_name="$${s_name#"$${s_name%%[![:space:]]*}"}"; \
              s_name="$${s_name%\"}"; s_name="$${s_name#\"}"; \
              s_name="$${s_name%\x27}"; s_name="$${s_name#\x27}"; \
              ;; \
            description:*) \
              s_desc="$${line#description:}"; \
              s_desc="$${s_desc#"$${s_desc%%[![:space:]]*}"}"; \
              if [ "$${s_desc}" = "|" ] || [ "$${s_desc}" = ">" ] || [ "$${s_desc}" = "|-" ] || [ "$${s_desc}" = ">-" ]; then \
                in_desc=1; s_desc=""; \
              else \
                in_desc=0; \
                s_desc="$${s_desc%\"}"; s_desc="$${s_desc#\"}"; \
                s_desc="$${s_desc%\x27}"; s_desc="$${s_desc#\x27}"; \
              fi; \
              ;; \
            [[:space:]]*) \
              if [ "$${in_desc}" -eq 1 ]; then \
                line="$${line#"$${line%%[![:space:]]*}"}"; \
                if [ -z "$${s_desc}" ]; then s_desc="$${line}"; else s_desc="$${s_desc} $${line}"; fi; \
              fi; \
              ;; \
            *) \
              in_desc=0; \
              ;; \
          esac; \
        done < "$${skill_path}"; \
        if [ -n "$${s_name}" ] && [ -n "$${s_desc}" ]; then \
          printf -- '- `%s`: **%s** — %s\n' "$${skill_path}" "$${s_name}" "$${s_desc}"; \
        elif [ -n "$${s_name}" ]; then \
          printf -- '- `%s`: **%s**\n' "$${skill_path}" "$${s_name}"; \
        elif [ -n "$${s_desc}" ]; then \
          printf -- '- `%s`: %s\n' "$${skill_path}" "$${s_desc}"; \
        else \
          printf -- '- `%s`\n' "$${skill_path}"; \
        fi; \
      done < <(find -L "$${skills_dir}" -maxdepth 3 -name "SKILL.md" | sort); \
    fi; \
  } > "$${target_file}"; \
};
endef

##@ AI agents. Module upgrade

ai/module/upgrade: export SUBMODULE_DIR = makefile-agents
ai/module/upgrade: ## Upgrade agents-dev module to latest tag in your project
	@##~ SUBMODULE_DIR=PATH           - submodule dir path. Should relative without parents (..)
	@##~                                Optional. By default, makefile-agents
	@##~ AGENTS_IS_NO_SUBMODULE=true  - because ai/module/upgrade runs on all sync targets
	@##~                                if you include agents-dev repo as no git submodule
	@##~                                sync targets will fail.
	@##~                                If you add agents-dev with no git submodule,
	@##~                                Add 'export AGENTS_IS_NO_SUBMODULE=true' on top you Makefile
	@##~                                to skip git submodule upgrade.
	@##~                                Optional.
	@${INCLUDE_ECHO} \
	if [ -n "$${AGENTS_IS_NO_SUBMODULE:-}" ]; then \
		echo_warn "AGENTS_IS_NO_SUBMODULE passed. Skip"; \
		exit 0; \
	fi; \
	if [ -n "$${__AI_AGENTS_IN_SUBMODULE:-}" ]; then \
		echo_warn "AI_AGENTS_IN_SUBMODULE passed. Skip"; \
		exit 0; \
	fi; \
	if [ "$(CURDIR)" == "$(__INC_MK_AI_ROOT_DIR)" ]; then \
		echo_warn "ai/module/upgrade runs in agents dev repo. Skip"; \
		exit 0; \
	fi; \
	$(MAKE) common/git/submodule/upgrade/latest


##@ AI agents. Dev container

.devcontainer:
	@mkdir -p "$(__DEV_CONTAINER_DIR)"

.prompt-input.md:
	@touch "$(CURDIR)/.prompt-input.md"

ai/sync/dev-container: export GITIGNORES_WITH_REQUIRED_RULES = $(__INC_MK_AI_ROOT_DIR)/.gitignore
ai/sync/dev-container: install/yq ai/module/upgrade common/git/check/gitignore .devcontainer .prompt-input.md ## Init/sync agents dev container in project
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

.clinerules:
	@mkdir -p "$(__CLINE_RULES_DIR)"

ai/sync/skills: export GITIGNORES_WITH_REQUIRED_RULES = $(__INC_MK_AI_ROOT_DIR)/.gitignore
ai/sync/skills: install/yq ai/module/upgrade common/git/check/gitignore .agents/skills .clinerules ## Init/sync agents skills in project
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
	fi; \
	if ! ai_sync_clinerules ".agents/skills" "$(__CLINE_RULES_DIR)"; then \
		exit_with_err "Cannot init/sync cline rules"; \
	fi

ai/cleanup/skills: ## Remove only skills from project
	@r_dir="$(__SKILLS_DEST_DIR)"; \
	if [ ! -d "$$r_dir" ]; then \
		exit 0; \
	fi; \
	rm -rvf "$$r_dir" "$(__CLINE_RULES_DIR)/agents-dev.md"; \
	rmdir --ignore-fail-on-non-empty "$(__CLINE_RULES_DIR)" 2>/dev/null || true

ai/sync: ai/sync/dev-container ai/sync/skills ## Init/sync agents skills and dev container in project
	@##~ $(CURDIR)/.ai-agents.yaml - this file should prepared
	@${INCLUDE_AGENTS} \
	__print_ai_sync_success "dev container and skills"

ai/ls/suits: ## List available base AI skills suits
	@${INCLUDE_AGENTS} \
	if ! ai_ls_suits "$(__SKILLS_SRC_DIR)"; then \
		exit_with_err "Cannot list base AI skills suits"; \
	fi

ai/ls/external: ## List available external AI skills repositories
	@${INCLUDE_AGENTS} \
	if ! ai_ls_external "$(__EXTERNAL_REPOS_FILE)" "$(__EXTERNAL_REPOS_STAT_FILE)"; then \
		exit_with_err "Cannot list external AI skills repositories"; \
	fi

ai/ls: ai/ls/suits ai/ls/external ## List all available base suits and external AI skills repositories

.PHONY: ai/sync/dev-container ai/cleanup/dev-container ai/sync/skills ai/cleanup/skills ai/sync ai/ls/suits ai/ls/external ai/ls ai/module/upgrade
