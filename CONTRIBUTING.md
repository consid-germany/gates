<!-- omit in toc -->
# Contributing to gates

First off, thanks for taking the time to contribute! ❤️

All types of contributions are encouraged and valued. See the [Table of Contents](#table-of-contents) for different ways to help and details about how this project handles them. Please make sure to read the relevant section before making your contribution. It will make it a lot easier for us maintainers and smooth out the experience for all involved. The community looks forward to your contributions. 🎉

> And if you like the project, but just don't have time to contribute, that's fine. There are other easy ways to support the project and show your appreciation, which we would also be very happy about:
> - Star the project
> - Tweet about it
> - Refer this project in your project's readme
> - Mention the project at local meetups and tell your friends/colleagues

<!-- omit in toc -->
## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [I Have a Question](#i-have-a-question)
    - [I Want To Contribute](#i-want-to-contribute)
    - [Reporting Bugs](#reporting-bugs)
    - [Suggesting Enhancements](#suggesting-enhancements)
    - [Your First Code Contribution](#your-first-code-contribution)
- [Styleguides](#styleguides)
    - [Commit Messages](#commit-messages)

## Code of Conduct

This project and everyone participating in it is governed by the
[Code of Conduct](https://github.com/consid-germany/gates/blob/main/CODE_OF_CONDUCT.md).
By participating, you are expected to uphold this code. Please report unacceptable behavior
to <hamburg@consid.com>.


## I Have a Question

> If you want to ask a question, we assume that you have read the available [Documentation](https://github.com/consid-germany/gates).

Before you ask a question, it is best to search for existing [Issues](https://github.com/consid-germany/gates/issues) that might help you. In case you have found a suitable issue and still need clarification, you can write your question in this issue. It is also advisable to search the internet for answers first.

If you then still feel the need to ask a question and need clarification, we recommend the following:

- Open an [Issue](https://github.com/consid-germany/gates/issues/new).
- Provide as much context as you can about what you're running into.
- Provide project and platform versions (nodejs, npm, etc), depending on what seems relevant.

We will then take care of the issue as soon as possible.

<!--
You might want to create a separate issue tag for questions and include it in this description. People should then tag their issues accordingly.

Depending on how large the project is, you may want to outsource the questioning, e.g. to Stack Overflow or Gitter. You may add additional contact and information possibilities:
- IRC
- Slack
- Gitter
- Stack Overflow tag
- Blog
- FAQ
- Roadmap
- E-Mail List
- Forum
-->

## I Want To Contribute

> ### Legal Notice <!-- omit in toc -->
> When contributing to this project, you must agree that you have authored 100% of the content, that you have the necessary rights to the content and that the content you contribute may be provided under the project licence. Please provide a [Contributor Agreement](https://github.com/consid-germany/gates/blob/main/CONTRIBUTOR_AGREEMENTS.md).

### Reporting Bugs

<!-- omit in toc -->
#### Before Submitting a Bug Report

A good bug report shouldn't leave others needing to chase you up for more information. Therefore, we ask you to investigate carefully, collect information and describe the issue in detail in your report. Please complete the following steps in advance to help us fix any potential bug as fast as possible.

- Make sure that you are using the latest version.
- Determine if your bug is really a bug and not an error on your side e.g. using incompatible environment components/versions (Make sure that you have read the [documentation](https://github.com/consid-germany/gates). If you are looking for support, you might want to check [this section](#i-have-a-question)).
- To see if other users have experienced (and potentially already solved) the same issue you are having, check if there is not already a bug report existing for your bug or error in the [bug tracker](https://github.com/consid-germany/gates/issues?q=label%3Abug).
- Also make sure to search the internet (including Stack Overflow) to see if users outside of the GitHub community have discussed the issue.
- Collect information about the bug:
    - Stack trace (Traceback)
    - OS, Platform and Version (Windows, Linux, macOS, x86, ARM)
    - Version of the interpreter, compiler, SDK, runtime environment, package manager, depending on what seems relevant.
    - Possibly your input and the output
    - Can you reliably reproduce the issue? And can you also reproduce it with older versions?

<!-- omit in toc -->
#### How Do I Submit a Good Bug Report?

> You must never report security related issues, vulnerabilities or bugs including sensitive information to the issue tracker, or elsewhere in public. Instead sensitive bugs must be sent by email to <hamburg@consid.com>.
<!-- You may add a PGP key to allow the messages to be sent encrypted as well. -->

We use GitHub issues to track bugs and errors. If you run into an issue with the project:

- Open an [Issue](https://github.com/consid-germany/gates/issues/new). (Since we can't be sure at this point whether it is a bug or not, we ask you not to talk about a bug yet and not to label the issue.)
- Explain the behavior you would expect and the actual behavior.
- Please provide as much context as possible and describe the *reproduction steps* that someone else can follow to recreate the issue on their own. This usually includes your code. For good bug reports you should isolate the problem and create a reduced test case.
- Provide the information you collected in the previous section.

Once it's filed:

- The project team will label the issue accordingly.
- A team member will try to reproduce the issue with your provided steps. If there are no reproduction steps or no obvious way to reproduce the issue, the team will ask you for those steps and mark the issue as `needs-repro`. Bugs with the `needs-repro` tag will not be addressed until they are reproduced.
- If the team is able to reproduce the issue, it will be marked `needs-fix`, as well as possibly other tags (such as `critical`), and the issue will be left to be [implemented by someone](#your-first-code-contribution).

<!-- You might want to create an issue template for bugs and errors that can be used as a guide and that defines the structure of the information to be included. If you do so, reference it here in the description. -->


### Suggesting Enhancements

This section guides you through submitting an enhancement suggestion for gates, **including completely new features and minor improvements to existing functionality**. Following these guidelines will help maintainers and the community to understand your suggestion and find related suggestions.

<!-- omit in toc -->
#### Before Submitting an Enhancement

- Make sure that you are using the latest version.
- Read the [documentation](https://github.com/consid-germany/gates) carefully and find out if the functionality is already covered, maybe by an individual configuration.
- Perform a [search](https://github.com/consid-germany/gates/issues) to see if the enhancement has already been suggested. If it has, add a comment to the existing issue instead of opening a new one.
- Find out whether your idea fits with the scope and aims of the project. It's up to you to make a strong case to convince the project's developers of the merits of this feature. Keep in mind that we want features that will be useful to the majority of our users and not just a small subset. If you're just targeting a minority of users, consider writing an add-on/plugin library.

<!-- omit in toc -->
#### How Do I Submit a Good Enhancement Suggestion?

Enhancement suggestions are tracked as [GitHub issues](https://github.com/consid-germany/gates/issues).

- Use a **clear and descriptive title** for the issue to identify the suggestion.
- Provide a **step-by-step description of the suggested enhancement** in as many details as possible.
- **Describe the current behavior** and **explain which behavior you expected to see instead** and why. At this point you can also tell which alternatives do not work for you.
- You may want to **include screenshots or screen recordings** which help you demonstrate the steps or point out the part which the suggestion is related to. You can use [LICEcap](https://www.cockos.com/licecap/) to record GIFs on macOS and Windows, and the built-in [screen recorder in GNOME](https://help.gnome.org/users/gnome-help/stable/screen-shot-record.html.en) or [SimpleScreenRecorder](https://github.com/MaartenBaert/ssr) on Linux. <!-- this should only be included if the project has a GUI -->
- **Explain why this enhancement would be useful** to most gates users. You may also want to point out the other projects that solved it better and which could serve as inspiration.

<!-- You might want to create an issue template for enhancement suggestions that can be used as a guide and that defines the structure of the information to be included. If you do so, reference it here in the description. -->

### Your First Code Contribution

The repository contains a directory for each component of the gates application:

- the `action` directory containing the implementation of the GitHub Action, which can be included in GitHub Action pipelines to check if a certain gate is in the `closed` state in order to cancel a workflow
- the `api` directory containing a serverless implementation of the gates API written in Rust (as specified in the `openapi.yaml` OpenAPI specification file)
- the `cdk` directory containing a NPM library with a (high level) AWS CDK construct helping with the deployment of the API and the UI in the AWS cloud
- the `ui` directory containing an implementation of a static frontend for the API written with SvelteKit and TypeScript.

If you want to work on one or multiple of the components, follow the instructions of the following sections which will provide detailed information on how to setup the different components of the gates application.

#### Documentation and Development Workflow

Every change keeps the documentation in `docs/` up to date (entry point: [docs/index.md](docs/index.md)):

- **Features** are described in `docs/features/` (template: `docs/features/template.md`). A pull request that changes a feature updates its page.
- **Important decisions** are recorded as ADRs in `docs/adr/` (template: `docs/adr/template.md`). Existing decisions are documented there, too.
- **Every new document** gets a row in `docs/index.md`.
- **Public contracts stay backward compatible** (API, action inputs and outputs, CDK construct props); see [ADR 0007](docs/adr/0007-public-contracts-and-backward-compatibility.md).

CI checks the index and fails a pull request that changes code without touching `docs/`, unless it has the label `no-docs`.

The repository also contains a workflow for AI coding agents (Claude Code): `CLAUDE.md` and `.claude/` (agents, skills, rules, scripts), described in [ADR 0001](docs/adr/0001-agent-workflow.md). Its quality gates run as a Git pre-commit hook. To enable them in your clone, run once:

```bash
git config core.hooksPath .claude/githooks
```

The gates are `.claude/scripts/pre-commit.sh` (secrets, format, lint, docs index, architecture, file sizes, packages); you can also run it by hand.
The gates build offline from the lock files, so install the packages first: `npm ci` in `ui/`, `action/` and `cdk/`, and in `api/` generate the models with `bash scripts/generate_openapi_models.sh` (Docker) before `cargo fetch`. A stale `api/openapi/` folder from an older checkout makes Cargo rewrite `api/Cargo.lock`; regenerate it instead of committing that change.

#### Developer Quick Start: `action` Component

The following instructions will help you with setting up the `action` component of the gates application. The component is provided in the `action` directory. After cloning the repository, change to the `action` directory and follow the instructions below.

##### Prerequisites

- [Node.js & npm](https://nodejs.org/en/download)

##### Installing dependencies

Install the dependencies using the following command:

```bash
npm install
```

##### Generating Models

Before running Cargo build you need to generate models for your project:

 Run the bash file inside scripts folder to generate the models
```bash
bash scripts/generate_openapi_models.sh
```

##### Running Tests

Execute the following command to run the unit tests:

```bash
npm run test
```

##### Check and Format Code

To check the code for desired code formatting, use the following command:

```bash
npm run check
```

In case of code formatting issues, use the following command to format the code automatically:

```bash
npm run format
```

##### Linting

Use the following command to run linting with ESLint:

```bash
npm run lint
```

##### Building the Action

To build the distribution package of the Action, you can use the following command:

```bash
npm run build
```

Note that this command is also automatically executed within the automated release workflow.


#### Developer Quick Start: `api` Component

The following instructions will help you with setting up the `api` component of the gates application. The component is provided in the `api` directory. After cloning the repository, change to the `api` directory and follow the instructions below.

##### Prerequisites

- [Rust](https://www.rust-lang.org/tools/install)
- [Cargo Lambda](https://www.cargo-lambda.info/guide/getting-started.html#step-1-install-cargo-lambda)
- [Docker](https://docs.docker.com/engine/install/)

##### Running Tests

Execute the following command to run the unit, acceptance and integration tests:

```bash
cargo test --all-features
```

##### Running the API locally

To run a local version of the API with a simulated AWS Lambda environment, you first have to start a local DynamoDB, e.g. with Docker:

```bash
docker run --rm -d --name dynamodb-local -p 8000:8000 amazon/dynamodb-local
```

Then, you can use Cargo Lambda to run the API in watch mode:

```bash
cargo lambda watch --features local
```

The local API is now accessible via: http://localhost:9000/api/


##### Check and Format Code

To check the code for desired code formatting, use the following command:

```bash
cargo fmt --all -- --check
```

In case of code formatting issues, use the following command to format the code automatically:

```bash
cargo fmt --all
```

##### Linting

Use the following command to run linting with Cargo Clippy:

```bash
cargo clippy --all-targets --all-features -- -W clippy::all -W clippy::pedantic -W clippy::nursery -D warnings
```

##### Building the API

To build the distribution binary of the API, you can use the following command:

```bash
cargo lambda build --arm64 --release
```

Note that this command is also automatically executed within the automated release workflow.

#### Developer Quick Start: `cdk` Component

The following instructions will help you with setting up the `cdk` component of the gates application. The component is provided in the `cdk` directory. After cloning the repository, change to the `cdk` directory and follow the instructions below.

##### Prerequisites

- [Node.js & npm](https://nodejs.org/en/download)

##### Installing dependencies

Install the dependencies using the following command:

```bash
npm install
```

##### Running Tests

Execute the following command to run the unit tests:

```bash
npm run test
```

##### Running Integ Tests

Execute the following command to run the [integ tests](https://docs.aws.amazon.com/cdk/api/v2/docs/integ-tests-alpha-readme.html):

```bash
npm run integ-test
```

##### Check and Format Code

To check the code for desired code formatting, use the following command:

```bash
npm run check
```

In case of code formatting issues, use the following command to format the code automatically:

```bash
npm run format
```

##### Linting

Use the following command to run linting with ESLint:

```bash
npm run lint
```

##### Building & Publishing the CDK Construct Library

To build the distribution package of the AWS CDK construct library, you can use the following commands:

```bash
npm run build
npm run package
```

Use the following command to publish the library (this is usually not required to be done manually):

```bash
npm run publish
```

Note that this command is also automatically executed within the automated release workflow.

#### Developer Quick Start: `ui` Component

The following instructions will help you with setting up the `ui` component of the gates application. The component is provided in the `ui` directory. After cloning the repository, change to the `ui` directory and follow the instructions below.

##### Prerequisites

- [Node.js & npm](https://nodejs.org/en/download)

##### Installing dependencies

Install the dependencies using the following command:

```bash
npm install
```

##### Creating `.env` Configuration File

Create a `.env` configuration file by copying the provided `.env.example` file:

```bash
cp .env.example .env
```

##### Running Unit Tests

Execute the following command to run the unit tests:

```bash
npm run test:unit
```

##### Running Integration Tests

In order to run the integration tests, you need to have a local version of the gates API up and running (take a look at the instructions for running the API locally).
When a local version of the API is running, you can use the following command to run the integration tests:

```bash
npm run test:integration
```

##### Check

To run Svelte checks, use the following command:

```bash
npm run check
```

##### Linting and Code Formatting

Use the following command to run code format checks and linting with Prettier & ESLint:

```bash
npm run lint
```

In case of code formatting issues, use the following command to format the code automatically:

```bash
npm run format
```

##### Running the UI locally

In order to run the UI locally, you need to have a local version of the gates API up and running (take a look at the instructions for running the API locally).
When a local version of the API is running, you can use the following command to run the ui locally in development mode:

```bash
npm run dev
```

##### Building the Static UI

To build the static UI, you can use the following commands:

```bash
npm run build
```

Note that this command is also automatically executed within the automated release workflow.

## Styleguides
### Commit Messages

We use the [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) specification for human and machine readable commit messages.

We use the following 4 types:

- `fix` for patching bugs in the code base
- `feat` for introducing new features
- `docs` for updating documentation (e.g. README.md file)
- `chore` for everything else

We use the following 6 scopes:

- `action` for changes of the GitHub Action implementation (action directory)
- `api` for changes of the api implementation (api directory)
- `cdk` for changes of the AWS CDK infrastructure construct implementation (cdk directory)
- `docs` for changes of the documentation (docs directory)
- `ui` for changes of the frontend implementation (ui directory)
- `release` for changes during the release

For breaking changes, a `!` is appended to the type/scope.


<!-- omit in toc -->
## Attribution
This guide is based on the **contributing-gen**. [Make your own](https://github.com/bttger/contributing-gen)!
