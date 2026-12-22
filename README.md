# setup-blender

This action installs [Blender](https://www.blender.org) on a GitHub Actions runner and adds it to `PATH`. It downloads Blender from the [releases of this repository](https://github.com/nangtani/setup-blender/releases), which hold unmodified copies of the official builds, so that CI jobs do not load Blender's own servers.

Supported runners: **Ubuntu** and **Windows**, both x64.

```yaml
name: Check
on: [push, pull_request]
jobs:
  check:
    strategy:
      matrix:
        os: [ubuntu-latest, windows-latest]
        blender-version: ['5.2', '5.3']
    runs-on: ${{ matrix.os }}
    steps:
      - uses: actions/checkout@v7
      - uses: nangtani/setup-blender@v1
        with:
          version: ${{ matrix.blender-version }}
      - run: blender --background --version
```

## Inputs

| Input | Default | What it is |
|---|---|---|
| `version` | `latest` | `5.3` for the newest 5.3 patch release, `5.3.1` for that exact one, or `latest`. Put quotes around it, because YAML reads `5.10` as `5.1` |
| `token` | `github.token` | Token used to download the release files |

## Outputs

| Output | What it is |
|---|---|
| `version` | The full version that was installed, such as `5.3.1` |
| `path` | Path of the Blender executable |

## Blender versions

Each Blender version is a release named after it, such as `5.3.1`. It holds the Linux and Windows archives and Blender's own checksum file, which the action checks each download against.

The [Mirror Blender](.github/workflows/mirror.yml) workflow looks for new 5.2 and 5.3 patch releases every week. To add another version, run it by hand with that version. To follow another series, add it to `SERIES` in the workflow.

## License

The action is under the [MIT License](LICENSE). Blender is under the [GNU General Public License](https://www.blender.org/about/license/), and each release links to its source code.
