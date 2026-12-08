# Copyright 2026
# license that can be found in the LICENSE file.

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
