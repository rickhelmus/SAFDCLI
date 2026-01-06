#!/usr/bin/env julia

# Build script for creating standalone SAFD CLI executable
# This script uses PackageCompiler to create a system image and standalone binary

using Pkg
using PackageCompiler

println("SAFD CLI Standalone Build Script")
println("=================================")

# Step 1: Activate the project environment
println("Activating project environment...")
Pkg.activate(@__DIR__)

# Step 2: Instantiate all dependencies
println("Instantiating dependencies...")
Pkg.instantiate()

# Step 3: Create system image with all dependencies
println("Creating system image...")

# Define the packages to include in the system image
packages = [
    "SAFDCLI",
    "SAFD",
    "MS_Import",
    "CSV",
    "DataFrames",
    "DSP",
    "Dierckx",
    "FileIO",
    "Logging",
    "LsqFit",
    "ProgressBars",
    "Statistics",
    "Dates"
]
#=
try
    # Create the system image
    create_sysimage(
        packages,
        sysimage_path = "SAFDCLI.so",
        precompile_execution_file = "src/SAFDCLI.jl"
    )
    println("✓ System image created successfully: SAFDCLI.so")
catch e
    println("✗ Failed to create system image: $e")
    exit(1)
end
=#

# Step 4: Create standalone executable
println("Creating standalone executable...")

try
    # Create the executable
    create_app(
        ".",
        "bin/safd-cli-app";
        force = true,
        filter_stdlibs = false,
        include_lazy_artifacts = true
    )
    println("✓ Standalone executable created successfully")
catch e
    println("✗ Failed to create standalone executable: $e")
    exit(1)
end

#=
# Step 5: Create distribution package
println("Creating distribution package...")

# Create distribution directory
dist_dir = "dist"
mkpath(dist_dir)

# Copy the executable
executable_name = "safd-cli"
if Sys.iswindows()
    executable_name *= ".exe"
elseif Sys.isapple()
    # macOS doesn't need extension
else
    # Linux
    executable_name = "safd-cli"
end

try
    # Copy the executable to dist directory
    cp("safd-cli", joinpath(dist_dir, executable_name); force = true)

    # Copy necessary data files
    cp("README.md", joinpath(dist_dir, "README.md"); force = true)
    cp("LICENSE", joinpath(dist_dir, "LICENSE"); force = true)  # If it exists

    println("✓ Distribution package created in: $dist_dir")
    println("  Executable: $(joinpath(dist_dir, executable_name))")
    println("  Documentation: $(joinpath(dist_dir, "README.md"))")

    # Make executable on Unix-like systems
    if !Sys.iswindows()
        run(`chmod +x $(joinpath(dist_dir, executable_name)`)
        println("✓ Made executable: $(joinpath(dist_dir, executable_name))")
    end

catch e
    println("✗ Failed to create distribution package: $e")
    exit(1)
end

println()
println("Build completed successfully!")
println("Standalone SAFD CLI is ready in: $dist_dir")
println()
println("To use the standalone CLI:")
println("1. Copy the $(executable_name) file to your desired location")
println("2. Add it to your PATH or run it directly")
println("3. Run: ./$(executable_name) --help")
=#