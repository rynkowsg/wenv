# wenv

`wenv` runs a command in a prepared environment: it assumes the IAM role named
in a module config, loads env vars from AWS SSM Parameter Store, then runs the
command.

```bash
aws-vault exec <aws-profile> -- wenv -- aws sts get-caller-identity
aws-vault exec <aws-profile> -- wenv -p <env-profile> -- tf apply
```

The module config (`wenv.yaml` in the current directory) is a map of profile
name to config:

```yaml
default:
  iam_role: "arn:aws:iam::${ACCOUNT_ID}:role/my-role"
  env_vars_from_ssm_paths_list:
    - /myapp/dev/API_KEY
```

The full list of fields and options is in the header of [`src/wenv`](src/wenv).

## Quick Start

Install [mise](https://mise.jdx.dev/) and hook it into the shell, then in the
repo:

```bash
mise trust
mise install
```

`wenv` also needs `envsubst` (from gettext), which is not in `mise.toml` yet.

## Layout

| Path                   | What it is                                     |
|------------------------|------------------------------------------------|
| `src/wenv`             | The script.                                    |
| `src/lib/ssm_env.bash` | SSM helpers sourced by `wenv`.                 |
| `mise.toml`            | Tools the repo needs, pinned with `mise.lock`. |
