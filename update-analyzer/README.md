# Update Analyzer Action

This GitHub Action automates the process of updating an analyzer's version within SonarQube. It checks out the `sonar-enterprise` repository, modifies the `build.gradle` file with the new version, and creates a pull request with the changes.

## Description

The action updates analyzer versions by:
1. Checking out the `sonar-enterprise` repository
2. Updating the analyzer version in the build.gradle file using sed commands
3. Creating a pull request with the changes using the specified GitHub token from Vault

## Prerequisites

The `secret-name` provided to the action must have the following permissions for the target repository (e.g., `SonarSource/sonar-enterprise`):

* `contents: write`
* `pull-requests: write`

An example PR how to request a token with those permissions can be found [here](https://github.com/SonarSource/re-terraform-aws-vault/pull/6693).

## Dependencies

This action depends on:
- [SonarSource/vault-action-wrapper@v3](https://github.com/SonarSource/vault-action-wrapper) for secure token retrieval
- [actions/checkout@v4](https://github.com/actions/checkout) for repository checkout
- [SonarSource/release-github-actions/create-pull-request](../create-pull-request) for pull request creation

## Inputs

| Input               | Description                                                                                                                                                                                                                                                           | Required | Default  |
|---------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------|----------|
| `release-version`   | The new version to set for the analyzer (e.g., `1.12.0.12345`).                                                                                                                                                                                                       | `true`   |          |
| `ticket-key`        | The Jira ticket number. Must start with `SONAR-`.                                                                                                                                                                                                                     | `true`   |          |
| `plugin-name`       | The language key used in the PR title and commit message. When `plugin-artifacts` is omitted, the action updates artifacts whose name stem is this key or this key followed by a hyphen and a family suffix. | `true`   |          |
| `secret-name`       | Name of the secret for GitHub token to fetch from the vault that has permissions to create pull requests in the target Github repository.                                                                                                                             | `true`   |          |
| `plugin-artifacts`  | Comma-separated list of exact artifact name stems (the `X` in `sonar-X-plugin` or `sonar-X-plugin-zip`). When set, this list controls which artifacts are updated. Blank entries are ignored. | `false`  |          |
| `base-branch`       | The base branch for the pull request.                                                                                                                                                                                                                                 | `false`  | `master` |
| `draft`             | A boolean value (`true`/`false`) to control if the pull request is created as a draft. When `true`, the commit message is prefixed with `[DO NOT MERGE]` instead of the ticket key.                                                                                   | `false`  | `false`  |
| `reviewers`         | A comma-separated list of GitHub usernames to request a review from (e.g., `user1,user2`).                                                                                                                                                                            | `false`  |          |
| `pull-request-body` | The body of the pull request.                                                                                                                                                                                                                                         | `false`  |          |

## Outputs

| Output             | Description                          |
|--------------------|--------------------------------------|
| `pull-request-url` | The URL of the created pull request. |

## Usage

### Basic usage

```yaml
- name: Update Analyzer
  uses: SonarSource/release-github-actions/update-analyzer@v1
  with:
    release-version: '1.12.0.12345'
    ticket-key: 'SONAR-12345'
    plugin-name: 'php'
    secret-name: 'sonar-php-release-automation'
```

### With draft pull request

```yaml
- name: Update Analyzer
  uses: SonarSource/release-github-actions/update-analyzer@v1
  with:
    release-version: '1.12.0.12345'
    ticket-key: 'SONAR-12345'
    plugin-name: 'php'
    secret-name: 'sonar-php-release-automation'
    draft: true
```

### With custom base branch and reviewers

```yaml
- name: Update Analyzer
  uses: SonarSource/release-github-actions/update-analyzer@v1
  with:
    release-version: '1.12.0.12345'
    ticket-key: 'SONAR-67890'
    plugin-name: 'java'
    secret-name: 'sonar-java-release-automation'
    base-branch: 'develop'
    reviewers: 'user1,user2'
    pull-request-body: 'This PR updates the Java analyzer to the latest version.'
```

### Using plugin-artifacts for multiple plugins

```yaml
- name: Update Multiple Analyzers
  uses: SonarSource/release-github-actions/update-analyzer@v1
  with:
    release-version: '1.12.0.12345'
    ticket-key: 'SONAR-12345'
    plugin-name: 'jvm'
    plugin-artifacts: 'java,kotlin,scala'
    secret-name: 'jvm-release-automation'
```

## Implementation Details

The action uses a composite action that:
- Uses the SonarSource Vault action wrapper to securely retrieve GitHub tokens
- Validates the ticket prefix
- Uses sparse checkout for efficient repository cloning (only the build.gradle file)
- Updates the version in `sonar-X-plugin` and `sonar-X-plugin-zip` coordinates while preserving the artifact name
- Creates pull requests with standardized naming conventions and commit messages
- Supports both single plugin updates and multiple plugin artifacts in one PR

## Error Handling

The action will fail with a non-zero exit code if:
- The ticket format is invalid (doesn't start with `SONAR-`)
- The Vault token retrieval fails
- The target repository checkout fails
- A requested plugin does not match a coordinate in `build.gradle`. The file is left intact.
- The build.gradle file modification fails
- The pull request creation fails

## Notes

- This action specifically targets the `sonar-enterprise` repository
- The action uses sparse checkout to minimize data transfer and processing time
- Branch naming follows the pattern: `{plugin-name}/update-analyzer-{release-version}`
- Commit messages and PR titles follow standardized formats for consistency
- The action supports both individual plugin updates and batch updates for multiple related plugins
- All GitHub tokens are securely retrieved from HashiCorp Vault using the SonarSource wrapper action
