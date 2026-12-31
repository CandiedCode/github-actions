# semantic-release

Works out the next version from your commit messages, then tags it and publishes a release with [semantic-release](https://semantic-release.org).

The action brings its own locked npm packages, so your repository only needs a release config.

## Usage

Add a `.releaserc.json` to your repository:

```json
{
  "branches": ["main"],
  "plugins": [
    ["@semantic-release/commit-analyzer", { "preset": "conventionalcommits" }],
    ["@semantic-release/release-notes-generator", { "preset": "conventionalcommits" }],
    "@semantic-release/github"
  ]
}
```

Then add a workflow. This one previews the release on pull requests and publishes from `main`:

```yaml
name: Release

on:
  push:
    branches: [main]
  pull_request:

permissions: {}

concurrency:
  group: release-${{ github.ref }}
  cancel-in-progress: false

jobs:
  release:
    # Dry runs do not work on forks, and Dependabot's unreviewed changes should
    # not run with a write token.
    if: >-
      github.event_name == 'push' ||
      (github.event.pull_request.head.repo.full_name == github.repository &&
      github.event.pull_request.user.login != 'dependabot[bot]')
    runs-on: ubuntu-latest
    permissions:
      contents: write
      issues: write
      pull-requests: write
    steps:
      - uses: actions/checkout@<commit-sha>
        with:
          fetch-depth: 0
          persist-credentials: false
      - uses: CandiedCode/github-actions/actions/semantic-release@<commit-sha>
        with:
          github-token: ${{ github.token }}
          dry-run: ${{ github.event_name == 'pull_request' }}
```

Replace each `<commit-sha>` with the full commit SHA of the release you want. Unlike a tag, a SHA cannot be moved to different code.

## Inputs

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `github-token` | Yes | | Token used to push tags and create releases. |
| `dry-run` | No | `false` | Check the config and preview the next version without publishing. Must be exactly `true` or `false`. |
| `working-directory` | No | `.` | Directory that contains the release config. |
| `extra-plugins` | No | | Space-separated npm packages to add, each with an exact version, such as `name@1.2.3`. |

Any [config file semantic-release supports](https://semantic-release.gitbook.io/semantic-release/usage/configuration) works, including YAML and JavaScript.

## Permissions

| Permission | Needed for |
| --- | --- |
| `contents: write` | Tags and releases. Dry runs need it too, because semantic-release tests whether it can push. |
| `issues: write`, `pull-requests: write` | Comments and labels on released issues and pull requests. |

To run with `contents: write` only, turn comments off:

```json
["@semantic-release/github", {
  "successCommentCondition": false,
  "failCommentCondition": false
}]
```

## Included plugins

`changelog`, `commit-analyzer`, `exec`, `git`, `github`, `npm` and `release-notes-generator`, plus the `conventionalcommits` preset. See [`package.json`](package.json) for versions.

The `npm` plugin runs the npm that comes with Node, not its own bundled copy, which has known vulnerabilities.

## Good to know

- **Fetch the full history.** Without `fetch-depth: 0`, semantic-release cannot find the last version.
- **Squash merging uses the squash commit's message, which is usually the pull request title.** The preview reads the branch's commits instead, so the two can disagree.
- **Dry runs do not test everything.** They skip the steps that change files or publish, and ignore the config's `branches` setting.
- **Dry runs fail on some branch names.** This affects branches that are themselves named like a maintenance branch (`1.x`, `1.1.x`), contain a comma, or are called `false`. Real releases from maintenance branches still work.
- **Dry runs switch branches.** They create or reset a local branch, named after the one being previewed, at the checked-out commit.
- **Always add a config.** Without one, semantic-release uses its defaults, which include publishing to npm.
- **Later steps in the job use Node 26.** Set up another version afterwards if you need one.
- **Plugins can use the release token.** This includes anything in `extra-plugins` and any command run by `exec`. Only add code you trust.
- **Install scripts are disabled.** An extra plugin that needs one will not work.
