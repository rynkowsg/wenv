# Changelog

## Unreleased

## 0.7.0 (2026-12-01)

- Move wenv to a dedicated repository.

## 0.6.0 (2026-09-03)

- Add --completion-bash: prints the shell completion candidates for wenv's own
  arguments, that is -p and --profile plus the profile names read from the
  module config.

## 0.5.0 (2026-07-20)

- Add env_vars_map: a map of ENV_VAR_NAME -> literal value, applied after role
  assumption and SSM loading. A non-null value is exported; a null value unsets
  the var (e.g. to drop a stale AWS_SESSION_TOKEN inherited from the parent
  environment).

## 0.4.2 (2026-07-20)

- Remove the now-unused repo-root machinery (REPO_ROOT, MODULE_PATH_REL,
  find_repo_root_dir) left over after the guard removal; git is no longer
  required.

## 0.4.1 (2026-07-20)

- Drop the "must be run from a module subdirectory" guard, so a module config
  (e.g. wenv.yaml) may live at the repo root.

## 0.4.0 (2026-07-20)

- Rename script to `wenv`. Also accept wenv.yaml / wenv.yml module configs,
  which are always processed through envsubst regardless of extension.

## 0.3.0 (2026-07-19)

- Add -p/--profile: module config is now a map of profile-name -> config; the
  selected profile (default "default") provides the fields. Existing configs
  moved under a single "default:" profile.

## 0.2.1 (2026-06-13)

- Fail if a ${VAR} referenced in a .tmpl config is unset or empty, instead of
  expanding it to "".

## 0.2.0 (2026-05-16)

- Support .tmpl module configs via envsubst; iam_role must now be a full ARN
  (role-path/name shorthands dropped); existing configs migrated to .tmpl.

## 0.1.1 (2026-05-13)

- Surface AWS CLI stderr instead of swallowing it, so the real cause of
  failures is visible.

## 0.1.0 (2026-03-23)

- Initial: assume iam_role, load env_vars_from_ssm_* from a (flat) module
  config, exec the given command.
