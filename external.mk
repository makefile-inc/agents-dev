# Copyright 2026
# license that can be found in the LICENSE file.

# INCLUDE_EXTERNAL_SKILLS - add next sh functions:
#   ai_sync_external_repos - synchronize external AI skills repositories from YAML config
#     Validates the repos config and state files, 
#     checks remote HEAD commits via git ls-remote, clones updated repositories, 
#     replaces destination directories, updates state metadata (commit, commit_date, sync_date in UTC), 
#     and removes obsolete repositories and state entries.
#     Diagnostics are written to stderr.
#     Function returns 0 on success, 1 on error.
#     Arguments:
#       $1 - path to external repositories YAML configuration file
#            Required.
#       $2 - path to external repositories sync state YAML file
#            Required.
#       $3 - destination directory path for cloned external skill repositories
#            Required.
#       $4 - temporary directory path used during repository cloning
#            Required.
define INCLUDE_EXTERNAL_SKILLS
${INCLUDE_YAML_UTILS} \
function ai_sync_external_repos() { \
	local repos_file="$$1"; \
	local stat_file="$$2"; \
	local external_dest_dir="$$3"; \
	local tmp_dir="$$4"; \
	if [ -z "$$repos_file" ] || [ ! -f "$$repos_file" ]; then \
		echo_error "External repos config file '$$repos_file' not found"; \
		return 1; \
	fi; \
	if ! yaml_check_valid_file "$$repos_file"; then \
		echo_error "External repos config file '$$repos_file' is invalid yaml"; \
		return 1; \
	fi; \
	if [ -z "$$stat_file" ]; then \
		echo_error "External repos stat file path is empty"; \
		return 1; \
	fi; \
	if [ -z "$$external_dest_dir" ]; then \
		echo_error "External skills destination dir is empty"; \
		return 1; \
	fi; \
	if [ -z "$$tmp_dir" ]; then \
		echo_error "Temp dir is empty"; \
		return 1; \
	fi; \
	function __extract_repo_url_from_cfg() { \
		local _raw_val="$$1"; \
		local repo_key="$$2"; \
		local url=""; \
		if ! url="$$(yaml_extract_val_from_file "$$repos_file" "[\"$$repo_key\"].url")"; then \
			echo_error "Cannot extract 'url' for repo '$$repo_key' from '$$repos_file'"; \
			return 1; \
		fi; \
		echo -n "$$(trim_spaces "$$url")"; \
		if [[ "$$url" == "null" ]]; then \
			url=""; \
		fi; \
		return 0; \
	}; \
	local -A repos_urls=(); \
	if ! yaml_extract_key_val_from_file "$$repos_file" "repos_urls" "__extract_repo_url_from_cfg"; then \
		echo_error "Cannot extract repositories config from '$$repos_file'"; \
		return 1; \
	fi; \
	if [[ "$${#repos_urls[@]}" == 0 ]]; then \
		echo_warn "No external repositories found in '$$repos_file'. Skip"; \
		return 0; \
	fi; \
	if ! mkdir -p "$$external_dest_dir" "$$tmp_dir"; then \
		echo_error "Cannot create directories '$$external_dest_dir' or '$$tmp_dir'"; \
		return 1; \
	fi; \
	if [ ! -s "$$stat_file" ]; then \
		printf '{}\n' > "$$stat_file"; \
	fi; \
	if ! yaml_check_valid_file "$$stat_file"; then \
		echo_error "External repos stat file '$$stat_file' is invalid yaml"; \
		return 1; \
	fi; \
	local repo_name=""; \
	for repo_name in "$${!repos_urls[@]}"; do \
		local repo_url="$${repos_urls[$$repo_name]}"; \
		if [ -z "$$repo_url" ]; then \
			echo_info "Empty repository URL for '$$repo_name'"; \
			return 1; \
		fi; \
		if [[ "$$repo_url" == "internal" ]]; then \
			echo_info "Skip internal repo '$$repo_name'"; \
			continue; \
		fi; \
		if [[ "$$repo_name" == *"/"* || "$$repo_name" == *".."* ]]; then \
			echo_error "Invalid external repository directory name '$$repo_name'"; \
			return 1; \
		fi; \
		local stat_key_prefix="[\"$$repo_name\"]"; \
		local prev_commit=""; \
		prev_commit="$$(yaml_extract_val_from_file "$$stat_file" "$${stat_key_prefix}.commit" 2>/dev/null || true)"; \
		prev_commit="$$(trim_spaces "$$prev_commit")"; \
		if [[ "$$prev_commit" == "null" ]]; then \
			prev_commit=""; \
		fi; \
		local target_dir="$${external_dest_dir}/$${repo_name}"; \
		if [ -n "$$prev_commit" ] && [ -d "$$target_dir" ]; then \
			local remote_head_line=""; \
			if remote_head_line="$$(git ls-remote "$$repo_url" HEAD 2>/dev/null)"; then \
				local remote_commit="$${remote_head_line%%[[:space:]]*}"; \
				remote_commit="$$(trim_spaces "$$remote_commit")"; \
				if [ -n "$$remote_commit" ] && [[ "$$remote_commit" == "$$prev_commit" ]]; then \
					echo_info "External repo '$$repo_name' is already up-to-date at commit '$$prev_commit'. Skip"; \
					continue; \
				fi; \
			fi; \
		fi; \
		local clone_dir="$${tmp_dir}/$${repo_name}"; \
		rm -rf "$$clone_dir"; \
		echo_info "Cloning external skills repo '$$repo_name' from '$$repo_url'..."; \
		if ! git clone --depth 1 "$$repo_url" "$$clone_dir"; then \
			echo_error "Failed to clone '$$repo_url' for '$$repo_name'"; \
			return 1; \
		fi; \
		local commit_hash=""; \
		if ! commit_hash="$$(git -C "$$clone_dir" rev-parse HEAD)"; then \
			echo_error "Failed to get HEAD commit hash for '$$repo_name'"; \
			return 1; \
		fi; \
		commit_hash="$$(trim_spaces "$$commit_hash")"; \
		if [ -n "$$prev_commit" ] && [[ "$$prev_commit" == "$$commit_hash" ]] && [ -d "$$target_dir" ]; then \
			echo_info "External repo '$$repo_name' is already at commit '$$commit_hash'. Skip copy"; \
			rm -rf "$$clone_dir"; \
			continue; \
		fi; \
		local commit_date=""; \
		if ! commit_date="$$(TZ=UTC0 git -C "$$clone_dir" log -1 --format=%cd --date=format-local:'%Y-%m-%d %H:%M:%S')"; then \
			echo_error "Failed to get HEAD commit date for '$$repo_name'"; \
			return 1; \
		fi; \
		local date_sync=""; \
		date_sync="$$(date -u '+%Y-%m-%d %H:%M:%S')"; \
		rm -rf "$${clone_dir}/.git"; \
		echo_info "Replacing '$$target_dir' with cloned content..."; \
		rm -rf "$$target_dir"; \
		if ! mv "$$clone_dir" "$$target_dir"; then \
			echo_error "Failed to move '$$clone_dir' to '$$target_dir'"; \
			return 1; \
		fi; \
		if ! yaml_set_key_in_file "$$stat_file" "$${stat_key_prefix}.commit" "$$commit_hash"; then \
			echo_error "Failed to write commit hash for '$$repo_name' to '$$stat_file'"; \
			return 1; \
		fi; \
		if ! yaml_set_key_in_file "$$stat_file" "$${stat_key_prefix}.commit_date" "$$commit_date"; then \
			echo_error "Failed to write commit date for '$$repo_name' to '$$stat_file'"; \
			return 1; \
		fi; \
		if ! yaml_set_key_in_file "$$stat_file" "$${stat_key_prefix}.date_sync" "$$date_sync"; then \
			echo_error "Failed to write sync date for '$$repo_name' to '$$stat_file'"; \
			return 1; \
		fi; \
	done; \
	local cur_ext_dir=""; \
	for cur_ext_dir in "$${external_dest_dir}"/*; do \
		if [ ! -d "$$cur_ext_dir" ]; then \
			continue; \
		fi; \
		local dir_name=""; \
		dir_name="$$(basename "$$cur_ext_dir")"; \
		if [ ! -v "repos_urls[$$dir_name]" ]; then \
			echo_warn "Removing obsolete external repository directory '$$cur_ext_dir'"; \
			if ! rm -rf "$$cur_ext_dir"; then \
				echo_error "Failed to remove obsolete directory '$$cur_ext_dir'"; \
				return 1; \
			fi; \
		fi; \
	done; \
	local -A existing_stat_keys=(); \
	if ! CAN_EMPTY_YAML_FILE=true yaml_extract_key_val_from_file "$$stat_file" "existing_stat_keys"; then \
		echo_error "Failed to read existing stat keys from '$$stat_file'"; \
		return 1; \
	fi; \
	local stat_k=""; \
	for stat_k in "$${!existing_stat_keys[@]}"; do \
		if [ ! -v "repos_urls[$$stat_k]" ]; then \
			echo_warn "Removing obsolete entry '$$stat_k' from '$$stat_file'"; \
			if ! yaml_delete_key_in_file "$$stat_file" "[\"$$stat_k\"]"; then \
				echo_error "Failed to delete obsolete key '$$stat_k' from '$$stat_file'"; \
				return 1; \
			fi; \
		fi; \
	done; \
	if ! YAML_SET_TYPE=raw yaml_set_key_in_file "$$stat_file" "" "sort_keys(.)"; then \
		echo_error "Failed to sort keys in '$$stat_file'"; \
		return 1; \
	fi; \
	echo_info "External skills repositories synced!"; \
	return 0; \
};
endef

##@ AI agents. External skills

.agent-dev/sync/external-skills/run: install/yq
	@${INCLUDE_EXTERNAL_SKILLS} \
	if ! ai_sync_external_repos "$(__EXTERNAL_REPOS_FILE)" "$(__EXTERNAL_REPOS_STAT_FILE)" "$(__EXTERNAL_SKILLS_DIR)" "$(__AI_TMP_DIR)"; then \
		exit_with_err "Cannot sync external skills repositories"; \
	fi

agent-dev/cleanup/tmp: ## Remove temporary AI sync directory
	@r_dir="$(__AI_TMP_DIR)"; \
	if [ ! -d "$$r_dir" ]; then \
		exit 0; \
	fi; \
	rm -rvf "$$r_dir"

agent-dev/external-skills/sync: ## Clone and update external skills repositories into skills/external
	@##~ $(__EXTERNAL_REPOS_FILE) - YAML config with external repositories metadata
	@$(call RUN_WITH_CLEANUP,.agent-dev/sync/external-skills/run,agent-dev/cleanup/tmp)

.PHONY: .agent-dev/sync/external-skills/run agent-dev/cleanup/tmp agent-dev/external-skills/sync
