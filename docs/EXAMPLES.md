# SAFD CLI Examples

This document provides detailed examples of using SAFD CLI for various mass spectrometry data processing scenarios.

## Example 1: Basic Single File Processing

### Command
```bash
safd-cli process data/sample.mzXML
```

### What it does
- Processes `sample.mzXML` with default parameters
- Uses default m/z range [0, 380]
- Saves results to current directory
- Uses faster safd_s3D algorithm

### Expected Output
```
[ Info: Starting SAFD processing for: data/sample.mzXML
[ Info: Importing mass spectrometry data...
[ Info: Running SAFD algorithm...
[ Info: Processing completed successfully!
[ Info: Results saved to: ./
```

### Files Generated
- `sample_features.csv` - Feature detection results
- `sample_SAFD_settings.txt` - Processing parameters

## Example 2: Custom Parameters for High-Resolution Data

### Command
```bash
safd-cli process orbitrap_sample.mzXML \
    --mz-range 50 600 \
    --resolution 60000 \
    --min-mass-width 0.005 \
    --r-threshold 0.85 \
    --min-intensity 2000 \
    --max-iter 25000 \
    --output-dir orbitrap_results/
```

### Use Case
- Orbitrap instrument data
- High mass resolution (60,000)
- Small mass peak width (0.005 Da)
- High R² threshold for quality control
- Higher minimum intensity

### Key Parameters
- `--resolution 60000`: For Orbitrap instruments
- `--min-mass-width 0.005`: High mass accuracy
- `--r-threshold 0.85`: Stricter quality control
- `--min-intensity 2000`: Higher sensitivity threshold

## Example 3: QToF Data Processing

### Command
```bash
safd-cli process qtof_sample.mzXML \
    --mz-range 100 400 \
    --resolution 20000 \
    --min-mass-width 0.02 \
    --min-intensity 1000 \
    --max-peak-width 150 \
    --output-dir qtof_results/
```

### Use Case
- QToF instrument data
- Standard resolution (20,000)
- Wider mass peak tolerance (0.02 Da)
- Standard intensity threshold
- Smaller peak width for faster processing

### Key Parameters
- `--resolution 20000`: Standard QToF resolution
- `--min-mass-width 0.02`: Wider tolerance
- `--max-peak-width 150`: Faster processing

## Example 4: Batch Processing Multiple Files

### Command
```bash
safd-cli batch /data/experiment_series/ \
    --mz-range 0 500 \
    --max-iter 20000 \
    --resolution 20000 \
    --min-intensity 1500 \
    --output-dir batch_processing_results/ \
    --verbose
```

### Use Case
- Process multiple samples from same experiment
- Consistent parameters across all files
- Verbose output for progress monitoring

### Directory Structure Expected
```
/data/experiment_series/
├── sample1.mzXML
├── sample2.mzXML
├── sample3.mzXML
└── control.mzXML
```

### Files Generated
- Individual feature files for each sample
- `SAFD_batch_settings.txt` - Batch summary
- Individual settings files for each sample

## Example 5: Targeted Analysis

### Command
```bash
safd-cli process targeted_analysis.mzXML \
    --mz-range 200 300 \
    --max-peak-width 200 \
    --min-intensity 500 \
    --signal-noise 3 \
    --min-peak-seconds 5 \
    --output-dir targeted_results/
```

### Use Case
- Focus on specific m/z range
- Longer chromatographic peaks expected
- Higher signal-to-noise ratio
- Longer minimum peak duration

### Key Parameters
- `--mz-range 200 300`: Limited to target range
- `--min-peak-seconds 5`: Expect longer peaks
- `--signal-noise 3`: Stricter noise filtering

## Example 6: Noisy Data Processing

### Command
```bash
safd-cli process noisy_sample.mzXML \
    --mz-range 0 400 \
    --max-iter 30000 \
    --max-peak-width 400 \
    --min-intensity 500 \
    --signal-noise 1 \
    --r-threshold 0.70 \
    --use-s3d \
    --output-dir noisy_processing/
```

### Use Case
- Very noisy data
- Need more iterations to converge
- Lower intensity threshold
- More relaxed R² threshold
- Use faster algorithm for noisy data

### Key Parameters
- `--max-iter 30000`: More iterations for convergence
- `--signal-noise 1`: Accept lower signal-to-noise
- `--r-threshold 0.70`: More relaxed fitting
- `--use-s3d`: Faster algorithm for noisy data

## Example 7: Quick Processing with Minimal Parameters

### Command
```bash
safd-cli process quick_sample.mzXML \
    --mz-range 0 380 \
    --min-intensity 2000 \
    --output-dir quick_results/ \
    --verbose
```

### Use Case
- Quick screening of data
- High intensity threshold to filter noise
- Standard m/z range
- Verbose output for monitoring

### Key Parameters
- `--min-intensity 2000`: High threshold for quick filtering
- Only essential parameters specified

## Example 8: Pharmaceutical Analysis

### Command
```bash
safd-cli process pharma_sample.mzXML \
    --mz-range 100 800 \
    --max-peak-width 30 \
    --resolution 20000 \
    --min-intensity 1000 \
    --signal-increase 3 \
    --min-peak-seconds 2 \
    --output-dir pharmaceutical_analysis/
```

### Use Case
- Pharmaceutical compound analysis
- Sharp chromatographic peaks
- Shorter peak width in time domain
- Sensitive signal increase detection

### Key Parameters
- `--max-peak-width 30`: Sharp pharmaceutical peaks
- `--signal-increase 3`: Sensitive to small increases
- `--min-peak-seconds 2`: Short peaks expected

## Example 9: Environmental Sample Analysis

### Command
```bash
safd-cli batch /environmental_samples/ \
    --mz-range 50 1000 \
    --max-iter 25000 \
    --resolution 20000 \
    --min-intensity 800 \
    --signal-noise 2 \
    --min-peak-seconds 4 \
    --output-dir environmental_results/
```

### Use Case
- Environmental monitoring samples
- Wide m/z range for diverse compounds
- Moderate processing parameters
- Batch processing for multiple samples

### Key Parameters
- `--mz-range 50 1000`: Wide range for diverse compounds
- `--min-peak-seconds 4`: Moderate peak durations

## Example 10: Using Different Algorithm Variants

### Standard SAFD
```bash
safd-cli process sample.mzXML --output-dir standard_results/
```
- Uses standard SAFD algorithm
- Default behavior

### Fast SAFD (Recommended)
```bash
safd-cli process sample.mzXML --use-s3d --output-dir fast_results/
```
- Uses safd_s3D algorithm
- 5x faster than standard
- Better handling of noisy wide peaks
- No data interpolation

## Example 11: Progress Monitoring

### Verbose Output
```bash
safd-cli process large_sample.mzXML --verbose
```

### Expected Verbose Output
```
[ Info: Starting SAFD processing for: large_sample.mzXML
[ Info: Validating input parameters...
[ Info: Importing mass spectrometry data...
[ Info: Data imported: 1500 scans, 8000 m/z points
[ Info: Running SAFD algorithm...
[ Info: Algorithm progress: 5000/20000 iterations
[ Info: Algorithm progress: 15000/20000 iterations
[ Info: Processing completed successfully!
[ Info: Results saved to: ./
```

## Example 12: Error Handling Demonstration

### Command with Error
```bash
safd-cli process nonexistent_file.mzXML
```

### Expected Error Output
```
[ Error: Error: File not found: nonexistent_file.mzXML
```

### Batch with Partial Errors
```bash
safd-cli batch /data/mixed_files/ --verbose
```

### Expected Output with Errors
```
[ Info: Starting batch SAFD processing for directory: /data/mixed_files/
[ Info: Found 5 files to process
[ Info: Processing file 1/5: good_sample.mzXML
[ Info: Processing file 2/5: corrupted_file.mzXML
[ Error: Error processing corrupted_file.mzXML: Invalid file format
[ Info: Processing file 3/5: another_good.mzXML
[ Info: Processing file 4/5: empty_file.mzXML
[ Error: Error processing empty_file.mzXML: No data found
[ Info: Processing file 5/5: final_sample.mzXML
[ Info: Batch processing completed!
[ Info: Processed 3/5 files successfully
```

## Tips for Different Data Types

### High-Resolution Orbitrap Data
- Use `--resolution 30000-60000`
- Use `--min-mass-width 0.005-0.01`
- Use higher `--r-threshold` (0.80-0.90)
- Use `--use-s3d` for faster processing

### QToF Data
- Use `--resolution 20000-30000`
- Use `--min-mass-width 0.01-0.02`
- Use standard `--r-threshold` (0.75)
- Adjust `--min-intensity` based on sensitivity

### Noisy Data
- Increase `--max-iter` (25000-30000)
- Decrease `--r-threshold` (0.70-0.75)
- Use `--use-s3d` for better handling
- Consider decreasing `--signal-noise`

### Clean Data
- Can use lower `--max-iter` (10000-15000)
- Can use higher `--r-threshold` (0.80-0.85)
- Standard parameters work well
- Faster processing possible