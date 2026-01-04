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
- `config`: Manage configuration settings
- `validate`: Validate input data and parameters
- `help`: Show help information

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