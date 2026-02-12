# Canonical Sync - Improvement Recommendations

Based on comprehensive architectural review by three independent agents.

## ✅ Implemented in This Update

### Critical Bugs Fixed
1. **Sed injection vulnerability** - Agent names with special chars (& / \) now properly escaped
2. **Word splitting in prune** - Skill names with spaces now handled correctly with while loop
3. **Pipeline error handling** - Added `set -o pipefail` to catch errors in jq pipes
4. **Exit code handling** - Script now exits 1 if sync fails (was always exiting 0)

### User Experience Improvements
1. **Concise AGENTS.md** - Reduced from verbose to essential quick reference (25 lines)
2. **Local canonical-sync skill** - Ships with deployment so agents know how to sync
3. **Self-documenting** - `.canonical/skills/canonical-sync/SKILL.md` provides full usage guide

---

## 🔥 High Priority (Recommended for v0.2)

### 1. Add JSON Config Validation
**Problem:** Malformed JSON silently fails, users think sync succeeded

**Solution:**
```bash
if ! jq empty "$CONFIG_FILE" 2>&1; then
  log_error "Invalid JSON in $CONFIG_FILE"
  exit 1
fi
```

**Impact:** Better error messages, faster debugging

---

### 2. Add Atomic Manifest Writes
**Problem:** If sync interrupted, manifest can be corrupted

**Solution:**
```bash
MANIFEST_TMP="$MANIFEST_PATH.tmp.$$"
echo "$MANIFEST_JSON" > "$MANIFEST_TMP"
mv "$MANIFEST_TMP" "$MANIFEST_PATH"  # Atomic on same filesystem
```

**Impact:** Prevents corruption on interruption/crashes

---

### 3. Add --dry-run Flag
**Problem:** Users can't preview changes without running sync

**Solution:**
```bash
if [[ "$DRY_RUN" == true ]]; then
  log_info "Would sync: $skill to $AGENT_SKILLS_DIR"
  continue  # Skip actual sync
fi
```

**Impact:** Users can verify changes before applying

---

### 4. Add Project Root Validation
**Problem:** Scripts fail silently if run from subdirectory

**Solution:**
```bash
if [[ ! -d ".canonical" ]]; then
  log_error "Must run from project root (no .canonical/ found)"
  exit 1
fi
```

**Impact:** Clear error messages for common mistake

---

### 5. Add Skill Name Validation
**Problem:** No constraints on skill names, can cause filesystem issues

**Solution:**
```bash
validate_skill_name() {
  local name="$1"
  if [[ ! "$name" =~ ^[a-z0-9_-]+$ ]]; then
    log_error "Skill name must be lowercase alphanumeric with dash/underscore"
    return 1
  fi
}
```

**Impact:** Prevents cross-platform issues (case sensitivity, special chars)

---

### 6. Add Bash Version Check
**Problem:** Scripts use Bash 4+ features but don't validate

**Solution:**
```bash
if [[ "${BASH_VERSINFO[0]}" -lt 4 ]]; then
  echo "ERROR: Bash 4.0+ required (found ${BASH_VERSION})"
  exit 1
fi
```

**Impact:** Clear error on old Bash (macOS default is 3.x)

---

## 🚀 Medium Priority (v0.3)

### 7. Per-Skill Agent Targeting
**Use case:** Large projects want different skills for different agents

**Proposed config:**
```json
{
  "skills": {
    "backend-api": {
      "enabled": true,
      "target_agents": ["claude", "codex"]  // Only these agents
    },
    "frontend-ui": {
      "enabled": true,
      "target_agents": ["claude"]  // Only Claude
    }
  }
}
```

**Impact:** Enables selective sync, reduces unnecessary file copying

---

### 8. Add Status Command
**Use case:** Check what's synced without running sync

**Proposed:**
```bash
bash canonical-sync.sh --status
# Output:
# 5 skills in .canonical/skills/
# 2 agents enabled: claude, codex
# Last sync: 2026-02-12 07:30 UTC
# All skills up to date
```

**Impact:** Visibility into sync state

---

### 9. Consolidate Manifests
**Problem:** Each agent has its own manifest (duplication)

**Proposed:** Single manifest at `.canonical/.manifest-state.json`
```json
{
  "version": "1.0",
  "last_sync": "2026-02-12T...",
  "agents": {
    "claude": {"skills": ["skill1", "skill2"]},
    "codex": {"skills": ["skill1", "skill2"]}
  }
}
```

**Impact:** Single source of truth, easier querying

---

### 10. Add Hooks System
**Use case:** Run custom scripts after sync (rebuild indexes, notify team)

**Proposed:**
```bash
# Support optional hooks
if [[ -x ".canonical/hooks/post-sync.sh" ]]; then
  bash ".canonical/hooks/post-sync.sh" "$AGENT_SKILLS_DIR"
fi
```

**Impact:** Extensibility for custom workflows

---

### 11. Add Skill Metadata (YAML Frontmatter)
**Problem:** SKILL.md is free-form, agents can't parse structure

**Proposed:**
```yaml
---
title: "My Skill"
category: "development"
tags: ["refactoring", "testing"]
status: "stable"  # stable | experimental | deprecated
version: "1.0"
---
# My Skill

Rest of markdown content...
```

**Impact:** Agents can extract structured metadata

---

### 12. Add Lock Files for Concurrency
**Problem:** Two syncs running simultaneously can race

**Solution:**
```bash
LOCK_FILE=".canonical/.sync.lock"
exec 200>"$LOCK_FILE"
flock -n 200 || { log_error "Sync already in progress"; exit 1; }
```

**Impact:** Prevents race conditions in CI/CD

---

## 🔮 Future (v1.0+)

### 13. Commands Sync Support
**Complexity:** Requires Markdown ↔ TOML conversion for some agents

**Status:** Deferred to v2 (correct decision for v1)

---

### 14. Optional Deployment Registry
**Use case:** Track which projects have canonical-sync deployed

**Note:** Would require central service, adds complexity. Consider only for large orgs (100+ projects).

---

### 15. Skill Validation Rules
**Proposed:**
```bash
# Validate SKILL.md structure
check_skill_md() {
  local file="$1"
  grep -q "^# " "$file" || return 1  # Must have H1 title
  grep -q "## Usage" "$file" || return 1  # Must have Usage section
}
```

**Impact:** Enforce skill quality standards

---

### 16. Cross-Project Skill Sharing
**Use case:** Monorepos want to share common skills across subprojects

**Complexity:** Would need skill inheritance/importing mechanism

---

### 17. MCP Server Integration (Cursor/Windsurf)
**Status:** Waiting for MCP skill protocol to mature

---

## 📊 Priority Matrix

| Priority | Feature | Effort | Impact | Risk |
|----------|---------|--------|--------|------|
| HIGH | JSON validation | 1h | High | Low |
| HIGH | Atomic writes | 1h | High | Low |
| HIGH | --dry-run flag | 2h | High | Low |
| HIGH | Root validation | 30m | Medium | Low |
| HIGH | Skill name validation | 1h | Medium | Low |
| HIGH | Bash version check | 15m | Medium | Low |
| MEDIUM | Per-skill targeting | 4h | High | Medium |
| MEDIUM | Status command | 2h | Medium | Low |
| MEDIUM | Consolidate manifests | 3h | Medium | Medium |
| MEDIUM | Hooks system | 2h | High | Low |
| MEDIUM | YAML metadata | 3h | Medium | Low |
| MEDIUM | Lock files | 1h | Medium | Low |
| LOW | Skill validation | 2h | Low | Low |
| LOW | Cross-project sharing | 8h+ | Medium | High |

---

## 🎯 Recommended Roadmap

### v0.2 (Bug Fix + Polish) - 1 week
- ✅ Fix critical bugs (sed injection, word splitting, exit codes) - DONE
- ✅ Add local canonical-sync skill - DONE
- ✅ Concise AGENTS.md - DONE
- Add JSON validation
- Add atomic writes
- Add --dry-run
- Add root validation
- Add Bash version check
- Add skill name validation

### v0.3 (Features) - 2-3 weeks
- Add status command
- Add hooks system
- Add YAML frontmatter support
- Add lock files for concurrency
- Consolidate manifests
- Improve error messages

### v0.4 (Advanced) - 1 month
- Per-skill agent targeting
- Skill validation rules
- Deployment versioning system
- Comprehensive CI/CD integration guide

### v1.0 (Commands Support) - 2-3 months
- Commands sync (Markdown ↔ TOML conversion)
- Full multi-agent testing
- Production hardening
- Performance optimizations

---

## 💡 Architecture Decisions to Maintain

### Keep (Don't Change)
1. **Copy-based sync** - Symlinks are unreliable across agents
2. **Per-project deployment** - Self-contained repos work best
3. **Pull model** - No central registry needed
4. **Manifest safety** - Preserves manually-added skills
5. **Non-destructive default** - --prune is opt-in

### Reconsider for v2
1. **Separate manifests per agent** - Could be consolidated
2. **No skill versioning** - Would help with dependencies
3. **No deployment tracking** - Could add optional registry for large orgs

---

## 🐛 Known Issues (Non-Critical)

1. **Copilot path likely wrong** - `.github/skills` may not be correct
2. **No Gemini/Qwen testing** - Untested in real environments
3. **No Linux portability testing** - `stat` command differs
4. **No large-scale testing** - Unknown performance with 100+ skills

---

## 📝 Documentation Improvements Needed

1. **README:** Add jq as REQUIRED (not just "recommended")
2. **INSTALL:** Clarify global command is optional
3. **README:** Add troubleshooting section
4. **INSTALL:** Add skill directory structure example
5. **README:** Document manifest safety system
6. **CHANGELOG:** Document breaking changes clearly

---

## 🎓 Lessons Learned

1. **Testing pays off** - 39 tests caught the bugs before production
2. **Agent UX matters** - Local skills/commands essential for discovery
3. **Error handling is critical** - Silent failures confuse users
4. **Documentation > code** - Clear docs prevent support burden
5. **Start simple** - Skills-only for v1 was correct decision

---

## Overall Assessment

**Current State:** B+ (Strong v0.1, production-ready with v0.2 polish)

**Strengths:**
- Sound architecture
- Comprehensive testing
- Self-contained deployment model
- Copy-based reliability

**Needs Work:**
- Error handling and validation
- Agent integration polish
- Advanced features (dry-run, status, hooks)

**Recommended Next Steps:**
1. Implement v0.2 bug fixes and polish (1 week)
2. Deploy to 3-5 pilot projects for feedback
3. Iterate based on real-world usage
4. Plan v0.3 feature additions

---

Generated: 2026-02-12 by three-agent architectural review
