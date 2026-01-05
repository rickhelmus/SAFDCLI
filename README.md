# SAFD CLI

A standalone command-line interface for the Statistical Analysis of Feature Detection (SAFD) Julia package. SAFD CLI provides easy access to mass spectrometry feature detection capabilities through an intuitive command-line interface.

## Overview

SAFD CLI is designed for processing mass spectrometry data to detect chromatographic features using the SAFD algorithm. It supports both single file processing and batch processing of multiple files, with configurable algorithm parameters and comprehensive logging.

## Features

- **Single File Processing**: Process individual mzXML/mzML files
- **Batch Processing**: Process multiple files with the same parameters
- **Configurable Parameters**: Full control over SAFD algorithm parameters
- **Input Validation**: Comprehensive validation of files and parameters
- **Progress Logging**: Detailed logging with configurable verbosity
- **Settings Tracking**: Automatic saving of processing parameters
- **Cross-Platform**: Works on Linux, macOS, and Windows

## Installation

### Prerequisites

1. **Julia 1.10+** - Download from [JuliaLang.org](https://julialang.org/downloads/)
2. **SAFD.jl Package** - Install using:
   ```julia
   using Pkg
   Pkg.add(PackageSpec(url="https://bitbucket.org/SSamanipour/safd.jl/src/master/"))
   ```
3. **MS_Import.jl Package** - Install using:
   ```julia
   using Pkg
   Pkg.add(PackageSpec(url="https://bitbucket.org/SSamanipour/ms_import.jl/src/master/"))
   ```

### Installation Options

#### Option 1: Development Installation

1. Clone or download this repository
2. Navigate to the project directory:
   ```bash
   cd /path/to/SAFD_CLI
   ```
3. Install dependencies:
   ```julia
   using Pkg
   Pkg.activate(".")
   Pkg.instantiate()
   ```
4. Make the CLI executable:
   ```bash
   chmod +x bin/safd-cli
   ```
5. Add to PATH (optional):
   ```bash
   export PATH="/path/to/SAFD_CLI/bin:$PATH"
   ```

#### Option 2: Direct Usage

Run the CLI directly with Julia:
```bash
julia bin/safd-cli [arguments]
```

#### Option 3: Standalone Installation (Recommended)

For users who want a self-contained executable that doesn't require Julia installation:

1. **Download the pre-built standalone binary** (when available) or build it yourself:

2. **Build your own standalone version**:

```bash
# Clone the repository
git clone https://github.com/your-repo/SAFD_CLI.git
cd SAFD_CLI

# Make the build script executable
chmod +x create_standalone.sh

# Run the build process
./create_standalone.sh
```

3. **Use the standalone executable**:

The standalone executable will be created in the `dist/` directory:

```bash
# Test the standalone version
./dist/safd-cli --help

# Add to PATH for system-wide access
sudo cp dist/safd-cli /usr/local/bin/
```

### Standalone Features

- **No Julia installation required** - The standalone version bundles the Julia runtime
- **Self-contained** - All dependencies are included in the binary
- **Portable** - Can be copied to any system and run directly
- **Same functionality** - Identical to the development version

### Standalone Limitations

- Larger file size due to bundled runtime
- Platform-specific binaries (build for each target platform)
- Requires Julia to build, but not to run

## Usage

### Basic Syntax

```bash
safd-cli [COMMAND] [OPTIONS]
```

### Commands

#### Process Single File

```bash
safd-cli process file.mzXML [options]
```

**Example:**
```bash
safd-cli process data/sample.mzXML \
    --mz-range 0 380 \
    --max-iter 20000 \
    --resolution 20000 \
    --output-dir results/
```

#### Batch Processing

```bash
safd-cli batch /path/to/files/ [options]
```

**Example:**
```bash
safd-cli batch /path/to/mzxml/files/ \
    --mz-range 0 380 \
    --max-peak-width 300 \
    --min-intensity 1000 \
    --output-dir batch_results/ \
    --verbose
```

#### Configuration

```bash
safd-cli config
```

Shows current default parameters.

### Algorithm Parameters

| Parameter | Short | Default | Description |
|-----------|-------|---------|-------------|
| `--max-iter` | `-i` | 20000 | Maximum number of iterations |
| `--max-peak-width` | `-w` | 300 | Maximum peak width in scans |
| `--resolution` | `-r` | 20000 | Mass resolution |
| `--min-mass-width` | | 0.01 | Minimum mass peak width |
| `--r-threshold` | | 0.75 | R² threshold for Gaussian fit |
| `--min-intensity` | | 1000 | Minimum intensity threshold |
| `--signal-increase` | | 5 | Signal increase threshold (%) |
| `--signal-noise` | | 2 | Signal-to-noise ratio |
| `--min-peak-seconds` | | 3 | Minimum peak width in seconds |

### Common Options

| Option | Short | Description |
|--------|-------|-------------|
| `--mz-range` | `-m` | m/z range [min max] |
| `--output-dir` | `-o` | Output directory for results |
| `--verbose` | `-v` | Enable verbose output |
| `--use-s3d` | | Use faster safd_s3D algorithm (recommended) |

## Parameter Guide

### Algorithm Parameters Explained

#### `max_numb_iter` (Default: 20000)
- Maximum iterations for the SAFD algorithm
- For normal LC-HRMS: 20000 iterations are usually sufficient
- Higher values may be needed for very noisy data

#### `max_t_peak_w` (Default: 300)
- Maximum number of scans within a chromatographic feature
- For pharmaceuticals with sampling rate < 3 Hz: 30 scans
- For safd_s3D: use higher values (300 for sampling rates < 3 Hz)

#### `res` (Default: 20000)
- Expected mass resolution of the instrument
- QToF systems: 20000 nominal resolution
- Orbitrap systems: 30000 nominal resolution
- Used as first guess for algorithm

#### `min_ms_w` (Default: 0.01)
- Minimum peak width in mass domain
- For small masses (60 < m/z < 250 Da): overwrites resolution-based width
- Smaller values for high-resolution instruments

#### `r_thresh` (Default: 0.75)
- R² threshold for Gaussian fit
- Values < 0.8 may result in false positives
- Higher values for stricter quality control

#### `min_int` (Default: 1000)
- Minimum intensity for feature detection
- QToF instruments: ~1000
- Adjust based on instrument sensitivity and noise level

#### `sig_inc_thresh` (Default: 5)
- Detection of overlapping features in time domain (%)
- Optimized value: ~5%
- Lower values for better peak separation

#### `S2N` (Default: 2)
- Signal-to-noise ratio for feature filtering
- Values > 2 produce good results
- Higher values for stricter filtering

#### `min_peak_w_s` (Default: 3)
- Minimum peak width in seconds
- For generic chromatographic runs: ~3 seconds
- Adjust based on expected peak widths

## Examples

### Example 1: Single File Processing

```bash
# Process a single file with default parameters
safd-cli process sample.mzXML

# Process with custom parameters
safd-cli process sample.mzXML \
    --mz-range 100 500 \
    --max-iter 15000 \
    --resolution 30000 \
    --min-intensity 500 \
    --output-dir results/
```

### Example 2: Batch Processing

```bash
# Process all files in a directory
safd-cli batch /data/experiment1/ \
    --mz-range 0 400 \
    --max-peak-width 200 \
    --output-dir batch_results/

# Process with verbose output
safd-cli batch /data/experiment1/ \
    --mz-range 0 400 \
    --verbose \
    --use-s3d
```

### Example 3: High-Resolution Data

```bash
# For Orbitrap data with high resolution
safd-cli process orbitrap_data.mzXML \
    --resolution 60000 \
    --min-mass-width 0.005 \
    --r-threshold 0.85 \
    --min-intensity 2000
```

### Example 4: Low-Resolution Data

```bash
# For QToF data with standard settings
safd-cli process qtof_data.mzXML \
    --resolution 20000 \
    --min-mass-width 0.02 \
    --min-intensity 1000
```

## Output Files

### Individual File Processing

For each processed file, SAFD CLI generates:

1. **Feature CSV File**: `filename_features.csv`
   - Contains detected features with all parameters
   - Columns: Nr, ScanNum, ScanInPeak, Rt, MinInPeak, MeasMass, MinMass, MaxMass, Area, Int

2. **Settings File**: `filename_SAFD_settings.txt`
   - Contains processing parameters used
   - Processing date and metadata

### Batch Processing

For batch processing, additional files are generated:

1. **Batch Settings File**: `SAFD_batch_settings.txt`
   - Summary of all processed files
   - Common parameters used
   - Processing statistics

## Error Handling

SAFD CLI includes comprehensive error handling:

- **File Validation**: Checks for file existence and format
- **Parameter Validation**: Validates parameter ranges
- **Progress Monitoring**: Reports processing status
- **Error Recovery**: Continues batch processing even if individual files fail

## Performance Tips

1. **Use safd_s3D**: The `--use-s3d` flag enables the faster algorithm (recommended)
2. **Memory Management**: Use appropriate `--max-peak-width` to control memory usage
3. **Batch Processing**: Use batch mode for multiple files to avoid repeated setup overhead
4. **Parallel Processing**: Consider running multiple CLI instances for different file sets

## Troubleshooting

### Common Issues

1. **"File not found"**: Check file path and ensure mzXML/mzML format
2. **"No features detected"**: Lower `--min-intensity` or `--signal-noise` parameters
3. **Memory errors**: Reduce `--max-peak-width` or process fewer files
4. **Long processing times**: Reduce `--max-iter` or use `--use-s3d`

### Getting Help

```bash
# Show help
safd-cli --help

# Show version
safd-cli --version

# Show configuration
safd-cli config
```

## Scientific Background

SAFD (Statistical Analysis of Feature Detection) is described in:

Samanipour et al. *Anal. Chem.* 2019, 91, 16, 10800–10807.
https://doi.org/10.1021/acs.analchem.9b02422

Please cite this reference when using SAFD CLI for your research.

## License

This project inherits the license from the original SAFD.jl package.

## Contributing

Issues and contributions are welcome! Please contact the developers for further information.

## Support

For issues related to:
- **SAFD Algorithm**: Refer to the original SAFD.jl repository
- **MS Data Import**: Refer to the MS_Import.jl repository  
- **CLI Issues**: Create an issue in this repository
