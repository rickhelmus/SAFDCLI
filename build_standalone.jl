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
