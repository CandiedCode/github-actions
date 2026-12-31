# github-actions

Shareable GitHub Actions for use across repositories.

## Actions

| Action | Description |
| --- | --- |
| [`semantic-release`](actions/semantic-release/README.md) | Version and publish a repository with a pinned semantic-release toolchain. |

## Contributing

- Each action lives in `actions/<name>/` with an `action.yaml` and a `README.md`.
- Pin third-party actions to a full commit SHA, with the version in a comment.
- Pull request titles follow [Conventional Commits](https://www.conventionalcommits.org). `feat:` and `fix:` publish a new release when squash merged.

Run the checks locally with [Bats](https://github.com/bats-core/bats-core) and [ShellCheck](https://www.shellcheck.net):

```bash
make check
```

Run `make` to see every command. The Makefile follows [this standard](https://github.com/CandiedCode/candiedbrain/blob/main/standards/makefile.md).
