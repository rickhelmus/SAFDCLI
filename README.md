# SAFD CLI

SAFD CLI is a lightweight command-line interface that wraps [MS_Import.jl](https://bitbucket.org/SSamanipour/ms_import.jl/src/master/), [SAFD.jl](https://bitbucket.org/SSamanipour/safd.jl/src/master/) and [CompCreate.jl](https://bitbucket.org/SSamanipour/compcreate.jl/src/master/) for data processing mass-spectrometry data. The project includes a development-mode CLI that runs on top of Julia as well as a prepackaged standalone app under `safd-cli-app/` (bundled Julia runtime).

> **NOTE** This software was mainly built as an LLM experiment, so take it with a grain of salt...

**Status:** actively maintained in this repository; the CLI wrapper is written to call into the `SAFDCLI` Julia code in `src/`.

**Contents:** bundled runtime and developer entry points are in `bin/` and `safd-cli-app/`; core code is in `src/SAFDCLI.jl`.

## Quickstart

Use the prebuilt standalone binary (no Julia required):

```bash
./safd-cli-app/bin/safd-cli --help
```

Run the development CLI with your system Julia (requires Julia 1.10+):

```bash
julia --project=. bin/safd-cli --help
```

## Installation

Development (from source):

```bash
git clone <repo-url>
cd SAFD_CLI
julia --project=. -e 'using Pkg; Pkg.instantiate()'
chmod +x bin/safd-cli
```

Build a standalone bundle (creates the self-contained app under `safd-cli-app/`):

```bash
chmod +x create_standalone.sh
./create_standalone.sh
# or run the Julia builder directly
julia build_standalone.jl
```

Notes:
- Building the standalone requires a working Julia toolchain on the build machine.
- The bundled app under `safd-cli-app/` includes the Julia runtime and libraries so end users do not need Julia installed.

## Usage

Basic syntax:

```bash
safd-cli [command] [options]
```

Common commands:
- `process <file>` — process a single mzML/mzXML file
- `batch <dir>` — process all supported files in a directory
- `config` — show or edit default parameters

Examples:

```bash
# single file
safd-cli process data/sample.mzXML --output-dir results/

# batch
safd-cli batch /data/experiment1/ --verbose --use-s3d
```

See `safd-cli --help` or the wrapper script for the full option list and parameter names.

## Files and layout

- `src/SAFDCLI.jl` — main Julia code implementing CLI logic and glue to SAFD
- `bin/safd-cli` — executable wrapper for development use (calls Julia)
- `safd-cli-app/` — prebuilt standalone application (bundled runtime)
- `create_standalone.sh`, `build_standalone.jl` — helper scripts to produce a standalone bundle
- `Project.toml`, `Manifest.toml` — Julia environment for development

## Development

To run the CLI in development mode with the project environment:

```bash
julia --project=. -e 'using Pkg; Pkg.instantiate()'
julia --project=. src/SAFDCLI.jl --help
```

Open `src/SAFDCLI.jl` to inspect argument parsing and how processing calls into the SAFD implementation.

If you modify dependencies, update `Project.toml` and run `Pkg.instantiate()`.

## Outputs

Processed runs generate CSV and settings files next to the output directory you specify. Typical outputs:
- `<name>_features.csv` — detected features
- `<name>_SAFD_settings.txt` — parameters used for the run
- Batch runs also produce a summary settings file for the batch.

## Building the standalone app

Use `create_standalone.sh` (wrapper) or `build_standalone.jl` (Julia script). Building requires:
- A working Julia installation on the build host
- Sufficient disk space for the bundled runtime

Example:

```bash
./create_standalone.sh
# outputs are placed into safd-cli-app/
```

## Citation & background

If you use this software in research, please cite the SAFD algorithm paper:

Samanipour et al., Anal. Chem. 2019, 91, 10800–10807. https://doi.org/10.1021/acs.analchem.9b02422

And if you use componentization:

Samanipour et al. *Environ. Sci. Technol.* 2018, 52, 8, 4694–4701. https://pubs.acs.org/doi/abs/10.1021/acs.est.8b00259

## Contributing

Issues, bug reports, and pull requests are welcome. For code changes:

1. Fork the repository and create a topic branch
2. Make changes and add tests where appropriate
3. Submit a pull request describing the change

## License

This repository follows the license of the SAFD implementation used by the project. Check the license details in the upstream SAFD.jl if unsure.

