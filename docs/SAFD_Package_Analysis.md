# SAFD Package Analysis

This document provides a comprehensive analysis of the real SAFD.jl package to understand its API and functionality for integration into the CLI.

## Overview

SAFD.jl (Statistical Analysis of Feature Detection) is a Julia package for feature detection of high resolution mass spectrometry data in profile mode. It fits a pseudo 3D Gaussian to the signal of features.

**Version**: 0.8.2  
**Documentation**: [https://doi.org/10.1021/acs.analchem.9b02422](https://doi.org/10.1021/acs.analchem.9b02422)

## Main Functions and API

### Primary SAFD Functions

#### 1. `safd_s3D()` - Main Feature Detection Function (Recommended)

```julia
rep_table,final_table = safd_s3D(
    mz_vals::Array{Float32,2},     # m x n matrix of m/z values
    mz_int::Array{Float32,2},      # m x n matrix of intensities  
    Rt::Array{Float32,1},          # Retention time vector
    FileName::Any,                 # File name for output
    path::String,                  # Output path
    max_numb_iter::Int64,          # Maximum iterations
    max_t_peak_w::Int64,           # Max scans in peak
    res::Int64,                    # Mass resolution
    min_ms_w::Float64,             # Min mass width
    r_thresh::Float64,             # R² threshold
    min_int::Int64,                # Min intensity
    sig_inc_thresh::Int64,         # Signal increase threshold %
    S2N::Int64,                    # Signal-to-noise ratio
    min_peak_w_s::Int64;           # Min peak width in seconds
    kwargs...
)
```

**Key Features:**
- 5x faster than original `safd()` 
- Handles noisy wide peaks in time domain
- No data interpolation - keeps data close to raw
- Supports kwargs for output configuration

#### 2. `safd()` - Original Implementation

```julia
rep_table,final_table = safd(
    mz_vals::Array{Float32,2},
    mz_int::Array{Float32,2}, 
    Rt::Array{Float32,1},
    FileName::Any,
    path::String,
    max_numb_iter::Int64,
    max_t_peak_w::Int64,
    res::Int64,
    min_ms_w::Float64,
    r_thresh::Float64,
    min_int::Int64,
    sig_inc_thresh::Int64,
    S2N::Int64,
    min_peak_w_s::Int64;
    kwargs...
)
```

**Note:** This function is deprecated and superseded by `safd_s3D()`.

#### 3. `safd_s3d_cent()` - Centroided Data Version

```julia
rep_table,final_table = safd_s3d_cent(
    mz_vals::Array{Float32,2},
    mz_int::Array{Float32,2},
    Rt::Array{Float32,1},
    FileName::Any,
    path::String,
    max_numb_iter::Int64,
    max_t_peak_w::Int64,
    res::Int64,
    min_ms_w::Float64,
    r_thresh::Float64,
    min_int::Int64,
    sig_inc_thresh::Int64,
    S2N::Int64,
    min_peak_w_s::Int64,
    method::String="RFM",    # "BG", "RFM", "MDM", "CT"
    mdm::Any=[];             # Mass delta model
    kwargs...
)
```

**Delta m/z Prediction Methods:**
- `"BG"`: Best guess based on resolution
- `"RFM"`: Random forest model prediction  
- `"MDM"`: User-provided delta m/z values
- `"CT"`: Constant delta m/z values

### Supporting Functions

#### Data Import Functions (requires MS_Import.jl)

```julia
# Single file import
mz_vals,mz_int,Rt = import_files_MS1(path, filenames, mz_thresh)

# Batch import
mz_vals_mat,mz_int_mat,Rt_mat = import_files_batch_MS1(path, mz_thresh)
```

#### Targeted Feature Detection

```julia
table = targetfeature(chrom, mz, mz_tol, min_int, min_pt=3, method="Peak")
```

#### Centroiding

```julia
mz_vals_cent,mz_int_cent,dm_c = centroid(mz_vals, mz_int, min_int, res)
```

#### Multicore Processing

```julia
safd_multicore(mz_vals, mz_int, Rt, FileName, path, max_numb_iter, ...)
```

## Data Structures and Types

### Input Data Requirements

1. **mz_vals**: `Array{Float32,2}` (m x n matrix)
   - m = number of scans
   - n = number of mass channels
   - Contains measured m/z values

2. **mz_int**: `Array{Float32,2}` (m x n matrix)  
   - Same dimensions as mz_vals
   - Contains corresponding intensity values

3. **Rt**: `Array{Float32,1}` 
   - Retention time vector (length m)

### Output Data Structures

1. **rep_table**: `Array{Float64,2}` 
   - Matrix containing all algorithm outputs (max_numb_iter × 14)

2. **final_table**: `DataFrame`
   - Filtered and processed results DataFrame
   - Columns: [:Nr, :ScanNum, :ScanInPeak, :Rt, :RtStart, :RtEnd, :MinInPeak, :MeasMass, :MinMass, :MaxMass, :Area, :Int, :FeatPurity, :MediRes]

## Configuration Parameters

### Algorithm Parameters with Defaults

```julia
max_numb_iter = 20000      # Maximum iterations
max_t_peak_w = 300         # Max scans within chromatographic feature  
res = 20000                # Expected mass resolution
min_ms_w = 0.01            # Minimum peak width in mass domain
r_thresh = 0.75            # R² threshold for Gaussian fit
min_int = 1000             # Minimum intensity for feature detection
sig_inc_thresh = 5         # Signal increase threshold (%)
S2N = 2                    # Signal-to-noise ratio
min_peak_w_s = 3           # Minimum peak width in seconds
```

### Parameter Recommendations

- **max_t_peak_w**: 
  - For pharmaceuticals with sampling rate < 3 Hz: 30 scans
  - For safd_s3D with sampling rate < 3 Hz: 300 scans

- **res**: 
  - QToF systems: ~20,000
  - Orbitrap systems: ~30,000

- **min_int**: 
  - QToF instruments: ~1,000

- **r_thresh**: 
  - Values < 0.8 may result in false positives

## Input Data Requirements

### File Formats
- **Primary**: mzXML files (via MS_Import.jl)
- **Alternative**: mzML files
- **Data Type**: Profile mode high-resolution mass spectrometry

### Data Import Dependencies
- **MS_Import.jl**: Required for file parsing and data conversion
- Provides proper formatting of mz_vals, mz_int, and Rt arrays

### m/z Range Filtering
```julia
mz_thresh = [min_mz, max_mz]  # e.g., [0, 380]
```

## Output Formats and Return Values

### File Outputs

1. **Feature Report CSV**: `{filename}_report.csv`
   - Contains all detected features with quantitative data
   - Format matches final_table DataFrame structure

2. **Settings File**: `{filename}_SAFD_settings.txt` (optional)
   - Contains processing parameters used
   - Generated based on `output_settings` kwargs

### Return Values

1. **rep_table**: Raw algorithm results matrix
2. **final_table**: Processed DataFrame with columns:
   - `Nr`: Feature number
   - `ScanNum`: Scan number
   - `ScanInPeak`: Scans in feature  
   - `Rt`: Retention time
   - `RtStart`: Retention time start
   - `RtEnd`: Retention time end
   - `MinInPeak`: Minutes in peak
   - `MeasMass`: Measured mass
   - `MinMass`: Minimum mass
   - `MaxMass`: Maximum mass
   - `Area`: Peak area
   - `Int`: Intensity
   - `FeatPurity`: Feature purity (1 or 2 Gaussian)
   - `MediRes`: Median resolution

## Dependencies and Imports

### Core Dependencies (Project.toml)
```
LsqFit = "2fda8390-95c7-5789-9bda-21331edee243"
Dierckx = "39dd38d3-220a-591b-8e3c-4c3a8c710a94"
Statistics = "10745b16-79ce-11e8-11f9-7d13ad32a3b2"
DataFrames = "a93c6f00-e57d-5684-b7b6-d8193f3e46c0"
CSV = "336ed68f-0bac-5ca0-87d4-7b16caf5d00b"
DSP = "717857b8-e6f2-59f4-9121-6e50c889abd2"
BenchmarkTools = "6e4b80f9-dd63-53aa-95a3-0cdb28fa8baf"
ProgressBars = "49802e3a-d2f1-5c88-81d8-b72133a6f568"
Dates = "ade2ca70-3891-5945-98fb-dc099432e06a"
Downloads = "f43a241f-c20a-4ad4-852c-f6b1247861c6"
EvoTrees = "f6006082-12f8-11e9-0c9c-0d5d367ab1e5"
FileIO = "5789e2e9-d7fb-5bc7-8068-2c6fae9b9549"
```

### Optional Dependencies
- **PyCall, Conda**: For machine learning features (Random Forest)
- **MS_Import.jl**: Required for file import (external package)

## Examples from Documentation

### Single File Processing
```julia
using SAFD
using MS_Import

# Import parameters
path = "/path/to/data"
filenames = ["sample.mzXML"]
mz_thresh = [0, 380]

# Algorithm parameters  
max_numb_iter = 20000
max_t_peak_w = 300
res = 20000
min_ms_w = 0.02
r_thresh = 0.75
min_int = 2000
sig_inc_thresh = 5
S2N = 2
min_peak_w_s = 3

# Import data
mz_vals, mz_int, Rt = import_files_MS1(path, filenames, mz_thresh)
FileName = filenames[1]

# Run SAFD
rep_table, final_table = safd_s3D(mz_vals, mz_int, Rt, FileName, path, 
    max_numb_iter, max_t_peak_w, res, min_ms_w, r_thresh, 
    min_int, sig_inc_thresh, S2N, min_peak_w_s)
```

### Batch Processing
```julia
function feature_detect_batch(path, max_numb_iter, max_t_peak_w, res, 
    min_ms_w, r_thresh, min_int, sig_inc_thresh, S2N, min_peak_w_s, mz_thresh)
    
    # Import all files
    mz_vales_mat, mz_int_mat, Rt_mat = import_files_batch_MS1(path, mz_thresh)
    
    # Process each file
    for i in 1:size(pathin_mat, 1)
        safd_s3D(mz_vales_mat[i], mz_int_mat[i], Rt_mat[i], m_mat[i], 
            pathin_mat[i], max_numb_iter, max_t_peak_w, res, min_ms_w, 
            r_thresh, min_int, sig_inc_thresh, S2N, min_peak_w_s)
    end
    
    # Save batch settings
    open(joinpath(path, "SAFD settings.txt"), "w") do io
        write(io, "Processing date = $(Dates.today())\n")
        # ... write parameters ...
    end
end
```

## Integration Considerations for CLI

### Key Integration Points

1. **Data Import**: Must use MS_Import.jl for proper file handling
2. **Function Selection**: Default to `safd_s3D()` for best performance
3. **Parameter Validation**: Ensure parameters fall within recommended ranges
4. **Output Handling**: Parse both rep_table and final_table outputs
5. **Error Handling**: Robust handling of import and processing failures
6. **Progress Tracking**: Utilize ProgressBars.jl for user feedback

### CLI Adaptations Needed

1. **Add MS_Import dependency**: For file import functionality
2. **Parameter mapping**: CLI params → SAFD function params
3. **Data type conversion**: CLI data → SAFD Array{Float32} format
4. **Output parsing**: Handle both matrix and DataFrame returns
5. **File path management**: Proper handling of input/output paths

### Command Line Parameter Mapping

| CLI Parameter | SAFD Parameter | Type | Default |
|---------------|----------------|------|---------|
| `--max-iter` | `max_numb_iter` | Int64 | 20000 |
| `--max-peak-width` | `max_t_peak_w` | Int64 | 300 |
| `--resolution` | `res` | Int64 | 20000 |
| `--min-mass-width` | `min_ms_w` | Float64 | 0.01 |
| `--r-threshold` | `r_thresh` | Float64 | 0.75 |
| `--min-intensity` | `min_int` | Int64 | 1000 |
| `--signal-increase` | `sig_inc_thresh` | Int64 | 5 |
| `--signal-noise` | `S2N` | Int64 | 2 |
| `--min-peak-seconds` | `min_peak_w_s` | Int64 | 3 |
| `--mz-range` | `mz_thresh` | Vector{Float64} | [0.0, 380.0] |

This analysis provides the foundation for replacing the mock CLI implementation with real SAFD functionality.