module SAFDCLI

using Base
using DataFrames
using Dates
using FileIO
using Logging
using CSV
using ProgressBars

# Import SAFD and MS_Import packages for mass spectrometry data processing
using SAFD
using MS_Import

# Import functions from dependencies
import SAFD: safd, safd_s3D
import MS_Import: import_files_MS1, import_files_batch_MS1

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
    :min_peak_w_s => 3
)

"""
Simple argument parser for SAFD CLI
"""
function parse_args(args::Vector{String})
    params = Dict{Symbol, Any}()
    
    # Set defaults
    params[:mz_range] = [0.0, 380.0]
    params[:max_numb_iter] = 20000
    params[:max_t_peak_w] = 300
    params[:res] = 20000
    params[:min_ms_w] = 0.01
    params[:r_thresh] = 0.75
    params[:min_int] = 1000
    params[:sig_inc_thresh] = 5
    params[:S2N] = 2
    params[:min_peak_w_s] = 3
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
    println("Statistical Analysis of Feature Detection - Command Line Interface")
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
    println("Statistical Analysis of Feature Detection")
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
    println("  output_dir: ./")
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
        mz_vals, mz_int, Rt = import_files_MS1(input_dir, filenames, mz_range_arg)
    catch e
        error("Failed to import MS data: $e")
    end
    
    # Convert to Float32 arrays as required by SAFD
    mz_vals = Float32.(mz_vals)
    mz_int = Float32.(mz_int)
    Rt = Float32.(Rt)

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

    # Final type assertions
    mz_vals = Array{Float32,2}(mz_vals)
    mz_int = Array{Float32,2}(mz_int)
    Rt = Array{Float32,1}(Rt)

    if params[:verbose]
        println("[Info] Data imported successfully")
        println("  Dimensions: $(size(mz_vals))")
        println("  m/z range: $(extrema(mz_vals[mz_vals .> 0]))")
        println("  RT range: $(extrema(Rt))")
        println("[Debug] mz_vals element type: $(eltype(mz_vals)), dims: $(ndims(mz_vals))")
        try
            println("[Debug] mz_vals sizes: ", (size(mz_vals)))
        catch
            println("[Debug] mz_vals print sizes failed")
        end
        println("[Debug] mz_int element type: $(eltype(mz_int)), dims: $(ndims(mz_int))")
        try
            println("[Debug] mz_int sizes: ", (size(mz_int)))
        catch
            println("[Debug] mz_int print sizes failed")
        end
        println("[Debug] Rt element type: $(eltype(Rt)), size: $(size(Rt))")
        println("[Debug] About to call SAFD.safd_s3D with positional arguments only")
        println("[Info] Starting SAFD processing...")
    end
    
    # Run SAFD algorithm
    try
        if params[:use_s3d]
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
        mz_vals_mat, mz_int_mat, Rt_mat = import_files_batch_MS1(input_dir, params[:mz_range])
    catch e
        error("Failed to import MS data for batch processing: $e")
    end
    
    # Convert to Float32 arrays as required by SAFD
    mz_vals_mat = Float32.(mz_vals_mat)
    mz_int_mat = Float32.(mz_int_mat)
    Rt_mat = Float32.(Rt_mat)
    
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
                result = safd_s3D(
                    mz_vals, mz_int, Rt, file_name, output_dir,
                    params[:max_numb_iter], params[:max_t_peak_w], params[:res],
                    params[:min_ms_w], params[:r_thresh], params[:min_int],
                    params[:sig_inc_thresh], params[:S2N], params[:min_peak_w_s]
                )
            else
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