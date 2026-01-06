# SAFD CLI Architecture

## Overview
A standalone command-line interface for the SAFD (Statistical Analysis of Feature Detection) Julia package, providing easy access to mass spectrometry feature detection capabilities.

## Key Components

### 1. Command Structure
```
safd-cli [COMMAND] [OPTIONS]
```

### 2. Commands
- `process`: Process single mass spectrometry file
- `batch`: Process multiple files in batch mode
- `config`: Show current configuration
- `help`: Show help information (via `--help` or `-h`)
- `version`: Show version information (via `--version`)

### 3. Processing Modes
- **Single File Mode**: Process one mzXML file at a time
- **Batch Mode**: Process multiple files with same parameters

### 4. Configuration Management
- Algorithm parameters (max_numb_iter, max_t_peak_w, res, etc.)
- Input/output paths
- Processing options (interpolation, noise handling)
- Default parameter profiles

### 5. Input/Output
- **Input**: mzXML files (via MS_Import.jl compatibility)
- **Output**: CSV files with feature detection results
- **Settings**: Text file with processing parameters

### 6. Parameter Categories

#### Algorithm Parameters
- `max_numb_iter`: Maximum iterations (default: 20000)
- `max_t_peak_w`: Maximum peak width in scans (default: 300)
- `res`: Mass resolution (default: 20000)
- `min_ms_w`: Minimum mass peak width (default: 0.01)
- `r_thresh`: R² threshold for Gaussian fit (default: 0.75)
- `min_int`: Minimum intensity (default: 1000)
- `sig_inc_thresh`: Signal increase threshold % (default: 5)
- `S2N`: Signal-to-noise ratio (default: 2)
- `min_peak_w_s`: Minimum peak width in seconds (default: 3)

#### Processing Options
- Use faster safd_s3D algorithm (recommended)
- Enable/disable data interpolation
- Set m/z range filtering
- Configure output verbosity

### 7. Error Handling
- Input file validation
- Parameter range checking
- Memory usage monitoring
- Progress reporting

### 8. Integration
- Depends on SAFD.jl and MS_Import.jl packages
- Requires Julia environment setup
- Cross-platform compatibility (Linux, macOS, Windows)

### 9. Standalone Deployment (New)

#### Standalone Architecture
The SAFD CLI now supports standalone deployment through PackageCompiler:

- **System Image**: Pre-compiled Julia system image with all dependencies
- **Standalone Executable**: Self-contained binary with bundled Julia runtime
- **Distribution Package**: Complete package for easy deployment

#### Build Process
1. **System Image Creation**: Uses PackageCompiler to create `SAFDCLI.so`
2. **Executable Generation**: Creates platform-specific binary
3. **Distribution Packaging**: Bundles executable with documentation

#### Deployment Options
- **Development Mode**: Requires Julia installation (original behavior)
- **Standalone Mode**: No Julia required (new capability)
- **Containerized**: Docker support for easy deployment

#### Standalone Benefits
- No Julia installation required on target systems
- All dependencies bundled in single executable
- Cross-platform support (build for each target)
- Identical functionality to development version

#### Standalone Limitations
- Larger file size due to bundled runtime
- Platform-specific binaries required
- Build process requires Julia and PackageCompiler
