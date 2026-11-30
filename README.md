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

## Install

`gen/wenv` is the whole tool in one file, so mise can install it with the
`http:` backend straight from the raw file at a tag. `wenv` calls `aws`, `jq`
and `yq`, so the entry lists them in `depends` and mise installs them first:

```toml
[tool_alias]
awscli = "aqua:aws/aws-cli"
jq = "aqua:jqlang/jq"
wenv = "http:wenv"
yq = "aqua:mikefarah/yq"

[tools]
# versions: https://github.com/aws/aws-cli/tags
# changelog: https://github.com/aws/aws-cli/blob/v2/CHANGELOG.rst
awscli = { version = "2.38.1", symlink_bins = "true" }

# releases: https://github.com/jqlang/jq/releases
# changelog: https://github.com/jqlang/jq/blob/master/NEWS.md
jq = "1.8.2"

# releases: https://github.com/rynkowsg/wenv/tags
wenv = {
    version = "0.6.0",
    url = "https://raw.githubusercontent.com/rynkowsg/wenv/v{{version}}/gen/wenv",
    bin = "wenv",
    depends = ["awscli", "jq", "yq"],
}

# releases: https://github.com/mikefarah/yq/releases
yq = "4.54.1"
```

`wenv` also needs `envsubst`, which comes from gettext and is installed with
the system package manager, not with mise.

mise cannot list the versions of an `http:` tool, so `mise outdated` skips it
and a bump is done by hand.

## Quick Start

Install [mise](https://mise.jdx.dev/) and hook it into the shell, then in the
repo:

```bash
mise trust
mise install
```

`wenv` also needs `envsubst` (from gettext), which is not in `mise.toml` yet.

## Layout

| Path                   | What it is                                               |
|------------------------|----------------------------------------------------------|
| `src/wenv`             | The script.                                              |
| `src/lib/ssm_env.bash` | SSM helpers sourced by `wenv`.                           |
| `gen/wenv`             | `wenv` packed with its helpers into one file, committed. |
| `Makefile`             | `make gen` regenerates `gen/wenv` with sosh.             |
| `CHANGELOG.md`         | Changes per version.                                     |
| `mise.toml`            | Tools the repo needs, pinned with `mise.lock`.           |
