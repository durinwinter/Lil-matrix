# Branch Rules

## Protected Branches

### `main`
- **Direct push**: BLOCKED for all users including repo owners
- **Merge**: CI merge only (factory gate must pass)
- **Required status checks**:
  - `durins-forge/factory-gate`
  - `durins-forge/static-analysis`
- **Dismiss stale reviews on push**: yes

### `scenarios/**`
- **Modification**: Requires maintainer review (human approval)
- **Agent commits**: BLOCKED — agents may not modify `/scenarios/`
- **Reason**: Holdout integrity — the scenarios directory is the evaluation truth

## Agent Access Rules

| Directory | Agent Read | Agent Write |
|-----------|-----------|-------------|
| `/specs/` | ✅ Yes | ✅ Yes (via PR) |
| `/scenarios/` | ❌ No | ❌ No |
| `/twin/` | ✅ Yes | ✅ Yes (via PR) |
| `/harness/` | ✅ Yes | ✅ Yes (via PR) |
| `/eval/` | ❌ No (rubric is holdout) | ❌ No |
| `/ops/` | ✅ Yes | ❌ No (human-controlled) |
| `/tools/` | ✅ Yes | ✅ Yes (via PR) |

## Enforcement

Agent context is constructed at CI time to explicitly exclude `/scenarios/` and `/eval/rubric.md`.
This is done via the `factory_ci.yaml` workflow which only checks out specific paths.
