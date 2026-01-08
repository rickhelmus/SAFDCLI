module SAFDCLI

using DataFrames
using Dates
using FileIO
using Logging
using CSV
using ProgressBars

# Import SAFD and MS_Import packages for mass spectrometry data processing
using SAFD
using MS_Import
using CompCreate

# Import functions from dependencies
import SAFD: safd, safd_s3D, safd_s3d_cent, centroid
import MS_Import: import_files_MS1, import_files_batch_MS1, import_files

export main, run_safd, run_batch_safd

# Default parameter configuration
const DEFAULT_PARAMS = Dict(
    :max_numb_iter => 20000,
    :max_t_peak_w => 300,
    :res => 20000,
    :min_ms_w => 0.01,
    :r_thresh => 0.75,
    :min_int => 1000,
    :sig_inc_thresh => 5,
    :S2N => 2,
    :min_peak_w_s => 3,
    :componentize => false,
    :mass_win_per => 0.75,
    :ret_win_per => 0.5,
    :comp_r_thresh => 0.85,
    :delta_mass => 0.004,
    :comp_min_int => 1000,
    :use_centroided => false,
    :centroid_method => "RFM",
    :mdm => Float64[]
)

"""
Simple argument parser for SAFD CLI
"""
function parse_args(args::Vector{String})
    params = Dict{Symbol, Any}()
    
    # Set defaults from DEFAULT_PARAMS
    for (key, value) in DEFAULT_PARAMS
        params[key] = value
    end
    
    # Set additional defaults
    params[:mz_range] = [0.0, 380.0]
    params[:output_dir] = "./"
    params[:verbose] = false
    params[:use_s3d] = true
    params[:command] = ""
    params[:input_path] = ""
    
    i = 1
    while i <= length(args)
        arg = args[i]
        
        if arg == "process" || arg == "batch" || arg == "config"
            params[:command] = arg
            i += 1
            if i <= length(args) && !startswith(args[i], "--")
                params[:input_path] = args[i]
                i += 1
            end
        elseif arg == "--help" || arg == "-h"
            params[:help] = true
            i += 1
        elseif arg == "--version"
            params[:version] = true
            i += 1
        elseif arg == "--mz-range" || arg == "-m"
            if i + 1 < length(args)
                try
                    params[:mz_range] = [parse(Float64, args[i+1]), parse(Float64, args[i+2])]
                    i += 3
                catch
                    error("Invalid m/z range values")
                end
            else
                error("m/z range requires two values")
            end
        elseif arg == "--max-iter" || arg == "-i"
            if i + 1 <= length(args)
                params[:max_numb_iter] = parse(Int, args[i+1])
                i += 2
            else
                error("max-iter requires a value")
            end
        elseif arg == "--max-peak-width" || arg == "-w"
            if i + 1 <= length(args)
                params[:max_t_peak_w] = parse(Int, args[i+1])
                i += 2
            else
                error("max-peak-width requires a value")
            end
        elseif arg == "--resolution" || arg == "-r"
            if i + 1 <= length(args)
                params[:res] = parse(Int, args[i+1])
                i += 2
            else
                error("resolution requires a value")
            end
        elseif arg == "--min-mass-width"
            if i + 1 <= length(args)
                params[:min_ms_w] = parse(Float64, args[i+1])
                i += 2
            else
                error("min-mass-width requires a value")
            end
        elseif arg == "--r-threshold"
            if i + 1 <= length(args)
                params[:r_thresh] = parse(Float64, args[i+1])
                i += 2
            else
                error("r-threshold requires a value")
            end
        elseif arg == "--min-intensity"
            if i + 1 <= length(args)
                params[:min_int] = parse(Int, args[i+1])
                i += 2
            else
                error("min-intensity requires a value")
            end
        elseif arg == "--signal-increase"
            if i + 1 <= length(args)
                params[:sig_inc_thresh] = parse(Int, args[i+1])
                i += 2
            else
                error("signal-increase requires a value")
            end
        elseif arg == "--signal-noise"
            if i + 1 <= length(args)
                params[:S2N] = parse(Int, args[i+1])
                i += 2
            else
                error("signal-noise requires a value")
            end
        elseif arg == "--min-peak-seconds"
            if i + 1 <= length(args)
                params[:min_peak_w_s] = parse(Int, args[i+1])
                i += 2
            else
                error("min-peak-seconds requires a value")
            end
        elseif arg == "--output-dir" || arg == "-o"
            if i + 1 <= length(args)
                params[:output_dir] = args[i+1]
                i += 2
            else
                error("output-dir requires a value")
            end
        elseif arg == "--verbose" || arg == "-v"
            params[:verbose] = true
            i += 1
        elseif arg == "--use-s3d"
            params[:use_s3d] = true
            i += 1
        elseif arg == "--use-centroided"
            params[:use_centroided] = true
            i += 1
        elseif arg == "--centroid-method"
            if i + 1 <= length(args)
                params[:centroid_method] = args[i+1]
                i += 2
            else
                error("centroid-method requires a value")
            end
        elseif arg == "--mdm"
            if i + 1 <= length(args)
                mdm_str = args[i+1]
                try
                    if isempty(mdm_str)
                        params[:mdm] = Float64[]
                    else
                        params[:mdm] = [parse(Float64, s) for s in split(mdm_str, ",")]
                    end
                catch
                    error("mdm requires numeric values (comma-separated or single value)")
                end
                i += 2
            else
                error("mdm requires a value")
            end
        elseif arg == "--componentize"
            params[:componentize] = true
            i += 1
        elseif arg == "--mass-win-per"
            if i + 1 <= length(args)
                params[:mass_win_per] = parse(Float64, args[i+1])
                i += 2
            else
                error("mass-win-per requires a value")
            end
        elseif arg == "--ret-win-per"
            if i + 1 <= length(args)
                params[:ret_win_per] = parse(Float64, args[i+1])
                i += 2
            else
                error("ret-win-per requires a value")
            end
        elseif arg == "--comp-r-thresh"
            if i + 1 <= length(args)
                params[:comp_r_thresh] = parse(Float64, args[i+1])
                i += 2
            else
                error("comp-r-thresh requires a value")
            end
        elseif arg == "--delta-mass"
            if i + 1 <= length(args)
                params[:delta_mass] = parse(Float64, args[i+1])
                i += 2
            else
                error("delta-mass requires a value")
            end
        elseif arg == "--comp-min-int"
            if i + 1 <= length(args)
                params[:comp_min_int] = parse(Int, args[i+1])
                i += 2
            else
                error("comp-min-int requires a value")
            end
        else
            error("Unknown argument: $arg")
        end
    end
    
    return params
end

"""
Show help information
"""
function show_help()
    println("SAFD CLI v0.1.0")
    println("SAFD.jl and CompCreate.jl wrapper")
    println()
    println("USAGE:")
    println("  safd-cli [COMMAND] [OPTIONS] [INPUT]")
    println()
    println("COMMANDS:")
    println("  process <file>    Process a single mass spectrometry file")
    println("  batch <directory> Process multiple files in batch mode")
    println("  config            Show current configuration")
    println()
    println("OPTIONS:")
    println("  --mz-range, -m <min> <max>      m/z range (default: 0 380)")
    println("  --max-iter, -i <value>          Maximum iterations (default: 20000)")
    println("  --max-peak-width, -w <value>    Maximum peak width in scans (default: 300)")
    println("  --resolution, -r <value>        Mass resolution (default: 20000)")
    println("  --min-mass-width <value>        Minimum mass peak width (default: 0.01)")
    println("  --r-threshold <value>           R² threshold (default: 0.75)")
    println("  --min-intensity <value>         Minimum intensity (default: 1000)")
    println("  --signal-increase <value>       Signal increase threshold % (default: 5)")
    println("  --signal-noise <value>          Signal-to-noise ratio (default: 2)")
    println("  --min-peak-seconds <value>      Minimum peak width in seconds (default: 3)")
    println("  --output-dir, -o <path>         Output directory (default: ./)")
    println("  --verbose, -v                   Enable verbose output")
    println("  --use-s3d                       Use faster safd_s3D algorithm (default: true)")
    println("  --use-centroided                Use centroided processing (runs centroid() then safd_s3d_cent) (default: false)")
    println("  --centroid-method <method>      Centroid delta m/z method: RFM,BG,MDM,CT (default: RFM)")
    println("  --mdm <v1,v2,...>               Delta m/z values for MDM method (comma-separated) (default: empty)")
    println("  --componentize                  Run componentization using CompCreate (default: false)")
    println("  --mass-win-per <value>          Mass window percentage for component matching (default: 0.75)")
    println("  --ret-win-per <value>           Retention time window percentage for component matching (default: 0.5)")
    println("  --comp-r-thresh <value>         Correlation threshold for component grouping (default: 0.85)")
    println("  --delta-mass <value>            Delta mass tolerance for component matching (default: 0.004)")
    println("  --comp-min-int <value>          Minimum intensity for components (default: 1000)")
    println()
    println("EXAMPLES:")
    println("  safd-cli process sample.mzXML")
    println("  safd-cli process data.mzXML --mz-range 100 500 --output-dir results/")
    println("  safd-cli batch /path/to/files/ --verbose")
    println("  safd-cli config")
    println()
    println("For more examples and documentation, see README.md")
end

"""
Show version information
"""
function show_version()
    println("SAFD CLI v0.1.0")
    println("SAFD.jl and CompCreate.jl wrapper")
    println("Julia $(string(VERSION))")
end

"""
Show current configuration
"""
function show_config()
    println("SAFD CLI Configuration")
    println("======================")
    println("Default Parameters:")
    for (k, v) in DEFAULT_PARAMS
        println("  $k: $v")
    end
    println()
    println("Current Settings:")
    println("  mz_range: [0.0, 380.0]")
    println("  use_s3d: true")
    println("  use_centroided: false")
    println("  centroid_method: RFM")
    println("  mdm: []")
    println("  output_dir: ./")
    println()
    println("CompCreate Parameters:")
    println("  componentize: false")
    println("  mass_win_per: 0.75")
    println("  ret_win_per: 0.5")
    println("  comp_r_thresh: 0.85")
    println("  delta_mass: 0.004")
    println("  comp_min_int: 1000")
end

"""
Validate input parameters and files
"""
function validate_inputs(file_or_path::String, params::Dict{Symbol, Any}, is_batch::Bool=false)
    if is_batch
        if !isdir(file_or_path)
            error("Batch mode requires a directory path")
        end
        files = readdir(file_or_path)
        mzxml_files = filter(f -> endswith(f, ".mzXML") || endswith(f, ".mzml"), files)
        if isempty(mzxml_files)
            error("No mzXML/mzML files found in directory: $file_or_path")
        end
    else
        if !isfile(file_or_path)
            error("File not found: $file_or_path")
        end
        if !endswith(file_or_path, ".mzXML") && !endswith(file_or_path, ".mzml")
            error("File must be mzXML or mzML format")
        end
    end
    
    # Validate parameter ranges
    if params[:max_numb_iter] < 1
        error("Maximum iterations must be positive")
    end
    
    if params[:max_t_peak_w] < 1
        error("Maximum peak width must be positive")
    end
    
    if params[:r_thresh] < 0 || params[:r_thresh] > 1
        error("R² threshold must be between 0 and 1")
    end
    
    if params[:min_int] < 0
        error("Minimum intensity must be non-negative")
    end
    
    # Validate centroid options
    if get(params, :use_centroided, false)
        allowed = Set(["RFM","BG","MDM","CT"])
        if !(params[:centroid_method] in allowed)
            error("centroid-method must be one of: RFM, BG, MDM, CT")
        end
        if haskey(params, :mdm) && !(isa(params[:mdm], AbstractVector) || isa(params[:mdm], Number))
            error("mdm must be a numeric scalar or array")
        end
    end

    return true
end



"""
Process a single file using real SAFD functionality
"""
function run_safd(input_file::String, params::Dict{Symbol, Any})
    println("SAFD CLI - Processing Single File")
    println("==================================")
    println("Input file: $input_file")
    println("Command: process")
    println()
    
    # Validate inputs
    validate_inputs(input_file, params, false)
    
    # Extract filename without extension
    file_name = splitext(basename(input_file))[1]
    output_dir = params[:output_dir]
    final_table = DataFrame()
    rep_table = nothing
    
    # Ensure output directory exists
    mkpath(output_dir)
    
    println("Processing Parameters:")
    println("  m/z range: $(params[:mz_range])")
    println("  max_numb_iter: $(params[:max_numb_iter])")
    println("  max_t_peak_w: $(params[:max_t_peak_w])")
    println("  resolution: $(params[:res])")
    println("  min_ms_w: $(params[:min_ms_w])")
    println("  r_thresh: $(params[:r_thresh])")
    println("  min_int: $(params[:min_int])")
    println("  sig_inc_thresh: $(params[:sig_inc_thresh])")
    println("  S2N: $(params[:S2N])")
    println("  min_peak_w_s: $(params[:min_peak_w_s])")
    println("  use_s3d: $(params[:use_s3d])")
    println("  output_dir: $output_dir")
    println()

    # Set up file paths
    input_dir = dirname(input_file)
    filenames = [basename(input_file)]

    chrom = nothing  # To hold chromatogram structure if needed
    
    if params[:verbose]
        println("[Info] Importing mass spectrometry data...")
    end
    
    # Debug: print function info and argument types
    if params[:verbose]
        println("[Debug] import_files_MS1 method candidates: ")
        try
            display(methods(import_files_MS1))
        catch
            println("[Debug] unable to display methods for import_files_MS1")
        end
        println("[Debug] input_dir: $input_dir, filenames: $filenames, mz_range: $(params[:mz_range])")
        println("[Debug] types: ", typeof(input_dir), ", ", typeof(filenames), ", ", typeof(params[:mz_range]))
    end

    # Import data using MS_Import
    try
        mz_range_arg = Float32.(params[:mz_range])
        if params[:verbose]
            println("[Debug] coerced mz_range to types: ", typeof(mz_range_arg), " -> ", mz_range_arg)
        end

        # Choose import function based on componentization requirement
        if get(params, :componentize, false)
            if params[:verbose]
                println("[Info] Using import_files() for componentization compatibility")
            end
            # Import chromatogram structure for CompCreate compatibility
            chrom = import_files(input_dir, filenames, mz_range_arg)
            # Extract data from chromatogram structure for SAFD processing
            mz_vals = chrom["MS1"]["Mz_values"]
            mz_int = chrom["MS1"]["Mz_intensity"]
            Rt = chrom["MS1"]["Rt"]
        else
            # Use original import function for SAFD-only processing
            mz_vals, mz_int, Rt = import_files_MS1(input_dir, filenames, mz_range_arg)
        end
    catch e
        error("Failed to import MS data: $e")
    end
    
    # Prepare numeric types based on centroiding choice
    if params[:use_centroided]
        # Keep data as Float64 for centroiding
        mz_vals = Float64.(mz_vals)
        mz_int = Float64.(mz_int)
        Rt = Float64.(Rt)
    else
        # Convert to Float32 arrays as required by SAFD
        mz_vals = Float32.(mz_vals)
        mz_int = Float32.(mz_int)
        Rt = Float32.(Rt)
    end

    # If Rt is a single scalar, expand it to match the number of scans
    if isa(Rt, Number)
        Rt = fill(Rt, size(mz_vals, 1))
    elseif ndims(Rt) != 1
        Rt = vec(Rt)
    end

    # Ensure mz_vals and mz_int are 2D matrices (m x n)
    if ndims(mz_vals) == 1
        mz_vals = reshape(mz_vals, :, 1)
    end
    if ndims(mz_int) == 1
        mz_int = reshape(mz_int, :, 1)
    end

    # Final type assertions (keep Float64 for centroiding until centroid() is applied)
    if params[:use_centroided]
        mz_vals = Array{Float64,2}(mz_vals)
        mz_int = Array{Float64,2}(mz_int)
        Rt = Array{Float64,1}(Rt)
    else
        mz_vals = Array{Float32,2}(mz_vals)
        mz_int = Array{Float32,2}(mz_int)
        Rt = Array{Float32,1}(Rt)
    end

    if params[:verbose]
        println("[Info] Data imported successfully")
        println("  Dimensions: $(size(mz_vals))")
        println("  m/z range: $(extrema(mz_vals[mz_vals .> 0]))")
        println("  RT range: $(extrema(Rt))")
        println("[Debug] mz_vals element type: $(eltype(mz_vals)), dims: $(ndims(mz_vals))")
        println("[Debug] mz_int element type: $(eltype(mz_int)), dims: $(ndims(mz_int))")
        println("[Debug] Rt element type: $(eltype(Rt)), size: $(size(Rt))")
        if params[:use_centroided]
            println("[Debug] Will centroid data using method: $(params[:centroid_method])")
        else
            println("[Debug] About to call SAFD.safd_s3D with positional arguments only")
            println("[Info] Starting SAFD processing...")
        end
    end
    
    # Run SAFD algorithm
    try
        if params[:use_s3d]
            if params[:use_centroided]
                if params[:verbose]
                    println("[Info] Using centroided safd_s3d_cent algorithm")
                end

                # Centroid the data using SAFD.centroid (expects Float64)
                try
                    mz_c, int_c = centroid(mz_vals, mz_int, params[:min_int], params[:res])
                catch e
                    error("Centroiding failed: $e")
                end

                # Convert centroided outputs to Float32 for safd_s3d_cent
                mz_c32 = Float32.(mz_c)
                int_c32 = Float32.(int_c)
                Rt32 = Float32.(Rt)

                result = safd_s3d_cent(
                    mz_c32, int_c32, Rt32, file_name, output_dir,
                    params[:max_numb_iter], params[:max_t_peak_w], params[:res],
                    params[:min_ms_w], params[:r_thresh], params[:min_int],
                    params[:sig_inc_thresh], params[:S2N], params[:min_peak_w_s],
                    params[:centroid_method], params[:mdm]
                )
            else
                if params[:verbose]
                    println("[Info] Using safd_s3D algorithm")
                end

                # Call safd_s3D and handle different return possibilities
                result = safd_s3D(
                    mz_vals, mz_int, Rt, file_name, output_dir,
                    params[:max_numb_iter], params[:max_t_peak_w], params[:res],
                    params[:min_ms_w], params[:r_thresh], params[:min_int],
                    params[:sig_inc_thresh], params[:S2N], params[:min_peak_w_s]
                )
            end

            if result === nothing
                rep_table = nothing
                final_table = DataFrame()
            elseif isa(result, Tuple) && length(result) == 2
                rep_table, final_table = result
            else
                rep_table = result
                final_table = DataFrame()
            end
        else
            if params[:verbose]
                println("[Info] Using safd algorithm (deprecated)")
            end

            result = safd(
                mz_vals, mz_int, Rt, file_name, output_dir,
                params[:max_numb_iter], params[:max_t_peak_w], params[:res],
                params[:min_ms_w], params[:r_thresh], params[:min_int],
                params[:sig_inc_thresh], params[:S2N], params[:min_peak_w_s];
                output_settings="specific"
            )

            if result === nothing
                rep_table = nothing
                final_table = DataFrame()
            elseif isa(result, Tuple) && length(result) == 2
                rep_table, final_table = result
            else
                rep_table = result
                final_table = DataFrame()
            end
        end
    catch e
        error("SAFD processing failed: $e")
    end
    
    # Check results
    if size(final_table, 1) == 0
        if params[:verbose]
            println("[Warning] No features detected in the data")
        end
    else
        if params[:verbose]
            println("[Info] Processing completed successfully")
            println("  Features detected: $(size(final_table, 1))")
        end
    end
    
    # Report output files
    feature_file = joinpath(output_dir, "$(file_name)_report.csv")
    settings_file = joinpath(output_dir, "$(file_name)_SAFD_settings.txt")
    
    if isfile(feature_file)
        println("  Features CSV: $feature_file")
    end
    
    if isfile(settings_file)
        println("  Settings: $settings_file")
    end
    
    # Optionally run componentization using CompCreate
    if get(params, :componentize, false)
        if isfile(feature_file)
            try
                if params[:verbose]
                    println("[Info] Running componentization (CompCreate)...")
                end

                # Call CompCreate.compcreate with parameters from params
                components_df = CompCreate.compcreate(
                    chrom,
                    feature_file,
                    params[:mass_win_per],
                    params[:ret_win_per],
                    params[:comp_r_thresh],
                    params[:delta_mass],
                    params[:comp_min_int]
                )

                # Save components DataFrame
                comp_file = joinpath(output_dir, "$(file_name)_components.csv")
                CSV.write(comp_file, components_df)
                println("  Components CSV: $comp_file")

            catch e
                println("[Error] Componentization failed: $e")
            end
        else
            if params[:verbose]
                println("[Warning] Features CSV not found, skipping componentization")
            end
        end
    end
    
    println("Processing completed successfully!")
    
    return rep_table, final_table
end
"""
Process multiple files in batch mode using real SAFD functionality
"""
function run_batch_safd(input_dir::String, params::Dict{Symbol, Any})
    println("SAFD CLI - Batch Processing")
    println("===========================")
    println("Input directory: $input_dir")
    println("Command: batch")
    println()
    
    # Validate inputs
    validate_inputs(input_dir, params, true)
    
    output_dir = params[:output_dir]
    mkpath(output_dir)
    
    # Find all mzXML/mzML files
    files = readdir(input_dir)
    mzxml_files = filter(f -> endswith(f, ".mzXML") || endswith(f, ".mzml"), files)
    
    println("Found $(length(mzxml_files)) files to process:")
    for file in mzxml_files
        println("  - $file")
    end
    println()

    if params[:verbose]
        println("[Info] Importing all files for batch processing...")
    end
    
    # Import all files using MS_Import batch function
    try
        if get(params, :componentize, false)
            if params[:verbose]
                println("[Info] Using import_files() for componentization compatibility in batch mode")
            end
            # For componentization, we need to import each file individually to get full chromatogram structures
            batch_chrom = Dict{String,Any}()
            mz_vals_mat = Array{Any}(undef, length(mzxml_files))
            mz_int_mat = Array{Any}(undef, length(mzxml_files))
            Rt_mat = Array{Any}(undef, length(mzxml_files))

            for (idx, fname) in enumerate(mzxml_files)
                if params[:verbose]
                    println("[Info] Importing file $idx/$(length(mzxml_files)): $fname")
                end
                chrom = import_files(input_dir, [fname], Float32.(params[:mz_range]))
                batch_chrom[fname] = chrom

                # Extract data from chromatogram structure for SAFD processing
                mz_vals_mat[idx] = chrom["MS1"]["Mz_values"]
                mz_int_mat[idx] = chrom["MS1"]["Mz_intensity"]
                Rt_mat[idx] = chrom["MS1"]["Rt"]
            end
        else
            # Use original batch import function for SAFD-only processing
            mz_vals_mat, mz_int_mat, Rt_mat = import_files_batch_MS1(input_dir, params[:mz_range])
            # Build mapping of filename => chromatogram tuple for componentization
            batch_chrom = Dict{String,Any}()
            for (idx, fname) in enumerate(mzxml_files)
                batch_chrom[fname] = (mz_vals_mat[idx], mz_int_mat[idx], Rt_mat[idx])
            end
        end
    catch e
        error("Failed to import MS data for batch processing: $e")
    end
    
    # Keep raw imported batch arrays; per-file typing/centroiding will be handled below
    # Rt_mat will be converted per-file as needed
    Rt_mat = Rt_mat
    
    if params[:verbose]
        println("[Info] Batch data imported successfully")
        println("  Files: $(length(mzxml_files))")
        println("  Data dimensions: $(size(mz_vals_mat))")
        println("[Info] Starting batch SAFD processing...")
    end
    
    # Process each file
    results = []
    successful_files = 0
    
    for i in ProgressBar(1:length(mzxml_files), printing_delay=0.1)
        file = mzxml_files[i]
        file_name = splitext(file)[1]
        
        if params[:verbose]
            println("[Info] Processing file $i/$(length(mzxml_files)): $file")
        end
        
        try
            # Get data for this file from the batch arrays
            mz_vals = mz_vals_mat[i]
            mz_int = mz_int_mat[i]
            Rt = Rt_mat[i]

            # Run SAFD algorithm and handle return variants
            if params[:use_s3d]
                if params[:use_centroided]
                    # Prepare data for centroiding (Float64)
                    mz_vals = Float64.(mz_vals)
                    mz_int = Float64.(mz_int)
                    Rt = Float64.(Rt)

                    # Ensure shapes
                    if ndims(mz_vals) == 1
                        mz_vals = reshape(mz_vals, :, 1)
                    end
                    if ndims(mz_int) == 1
                        mz_int = reshape(mz_int, :, 1)
                    end

                    # Centroid
                    try
                        mz_c, int_c = centroid(mz_vals, mz_int, params[:min_int], params[:res])
                    catch e
                        error("Centroiding failed for $file: $e")
                    end

                    # Convert centroided outputs to Float32 for safd_s3d_cent
                    mz_c32 = Float32.(mz_c)
                    int_c32 = Float32.(int_c)
                    Rt32 = Float32.(Rt)

                    result = safd_s3d_cent(
                        mz_c32, int_c32, Rt32, file_name, output_dir,
                        params[:max_numb_iter], params[:max_t_peak_w], params[:res],
                        params[:min_ms_w], params[:r_thresh], params[:min_int],
                        params[:sig_inc_thresh], params[:S2N], params[:min_peak_w_s],
                        params[:centroid_method], params[:mdm]
                    )
                else
                    # Prepare Float32 inputs for safd_s3D
                    mz_vals = Float32.(mz_vals)
                    mz_int = Float32.(mz_int)
                    Rt = Float32.(Rt)

                    result = safd_s3D(
                        mz_vals, mz_int, Rt, file_name, output_dir,
                        params[:max_numb_iter], params[:max_t_peak_w], params[:res],
                        params[:min_ms_w], params[:r_thresh], params[:min_int],
                        params[:sig_inc_thresh], params[:S2N], params[:min_peak_w_s]
                    )
                end
            else
                # Prepare Float32 inputs for legacy safd
                mz_vals = Float32.(mz_vals)
                mz_int = Float32.(mz_int)
                Rt = Float32.(Rt)

                result = safd(
                    mz_vals, mz_int, Rt, file_name, output_dir,
                    params[:max_numb_iter], params[:max_t_peak_w], params[:res],
                    params[:min_ms_w], params[:r_thresh], params[:min_int],
                    params[:sig_inc_thresh], params[:S2N], params[:min_peak_w_s];
                    output_settings="general"
                )
            end

            if result === nothing
                rep_table = nothing
                final_table = DataFrame()
            elseif isa(result, Tuple) && length(result) == 2
                rep_table, final_table = result
            else
                rep_table = result
                final_table = DataFrame()
            end

            push!(results, (file, rep_table, final_table))
            successful_files += 1

            if params[:verbose]
                println("  ✓ Success - Features: $(size(final_table, 1))")
            end

            # Optionally run componentization using CompCreate per file
            if get(params, :componentize, false)
                feature_file = joinpath(output_dir, "$(file_name)_report.csv")
                if isfile(feature_file)
                    try
                        features_df = CSV.read(feature_file, DataFrame)
                        chrom = batch_chrom[file]

                        # Call CompCreate.compcreate with parameters from params
                        components_df = CompCreate.compcreate(
                            chrom,
                            features_df,
                            params[:mass_win_per],
                            params[:ret_win_per],
                            params[:comp_r_thresh],
                            params[:delta_mass],
                            params[:comp_min_int]
                        )

                        comp_file = joinpath(output_dir, "$(file_name)_components.csv")
                        CSV.write(comp_file, components_df)
                        if params[:verbose]
                            println("  Components CSV: $comp_file")
                        end
                    catch e
                        if params[:verbose]
                            println("[Error] Componentization failed for $file: $e")
                        end
                    end
                else
                    if params[:verbose]
                        println("[Warning] Features CSV not found for $file, skipping componentization")
                    end
                end
            end

        catch e
            if params[:verbose]
                println("  ✗ Error: $e")
            else
                print("!")
            end
            continue
        end
    end
    
    # Save batch settings file
    settings_file = joinpath(output_dir, "SAFD_batch_settings.txt")
    open(settings_file, "w") do io
        write(io, "SAFD Batch Processing Settings\n")
        write(io, "===============================\n")
        current_time = Dates.format(now(), "YYYY-mm-dd HH:MM")
        write(io, "Processing date: $current_time\n")
        write(io, "Input directory: $input_dir\n")
        write(io, "Files found: $(length(mzxml_files))\n")
        write(io, "Files processed successfully: $successful_files\n")
        write(io, "Success rate: $(round(successful_files/length(mzxml_files)*100, digits=1))%\n\n")
        write(io, "Algorithm Parameters:\n")
        write(io, "  max_numb_iter: $(params[:max_numb_iter])\n")
        write(io, "  max_t_peak_w: $(params[:max_t_peak_w])\n")
        write(io, "  res: $(params[:res])\n")
        write(io, "  min_ms_w: $(params[:min_ms_w])\n")
        write(io, "  r_thresh: $(params[:r_thresh])\n")
        write(io, "  min_int: $(params[:min_int])\n")
        write(io, "  sig_inc_thresh: $(params[:sig_inc_thresh])\n")
        write(io, "  S2N: $(params[:S2N])\n")
        write(io, "  min_peak_w_s: $(params[:min_peak_w_s])\n")
        write(io, "  mz_range: $(params[:mz_range])\n")
        write(io, "  use_s3d: $(params[:use_s3d])\n\n")
        write(io, "Successfully Processed Files:\n")
        for (file, _, _) in results
            write(io, "  $file\n")
        end
        write(io, "\nFailed Files:\n")
        for file in mzxml_files
            if !any(r -> r[1] == file, results)
                write(io, "  $file\n")
            end
        end
    end
    
    if !params[:verbose]
        println()  # New line after dots
    end
    
    println()
    println("Batch processing completed!")
    println("Processed $successful_files/$(length(mzxml_files)) files successfully")
    if successful_files > 0
        total_features = sum(size(final_table, 1) for (_, _, final_table) in results)
        println("Total features detected: $total_features")
    end
    println("Batch settings saved to: $settings_file")
    
    return results
end

"""
Main entry point for the CLI
"""
function main()
    # Get command line arguments
    args = length(ARGS) > 0 ? ARGS : ["--help"]
    
    try
        # Parse command line arguments
        params = parse_args(args)
        
        # Handle special commands
        if get(params, :help, false)
            show_help()
            return
        end
        
        if get(params, :version, false)
            show_version()
            return
        end
        
        # Route to appropriate command
        command = params[:command]
        input_path = params[:input_path]
        
        if command == "process"
            if isempty(input_path)
                error("Process command requires a file argument")
            end
            run_safd(input_path, params)
            
        elseif command == "batch"
            if isempty(input_path)
                error("Batch command requires a directory argument")
            end
            run_batch_safd(input_path, params)
            
        elseif command == "config"
            show_config()
            
        else
            show_help()
        end
        
    catch e
        println("Error: $e")
        println("Use 'safd-cli --help' for usage information.")
        exit(Int32(1))
    end
end

"""
Julia main entry point for compiled applications
"""
function julia_main()
    try
        main()
    catch
        Base.invokelatest(Base.display_error, Base.catch_stack())
        return Int32(1)
    end
    return Int32(0)
end

end # module
