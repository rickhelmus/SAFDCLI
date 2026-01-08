#!/usr/bin/env julia

# Build script for creating standalone SAFD CLI executable
# This script uses PackageCompiler to create a system image and standalone binary

using Pkg
using PackageCompiler

println("SAFD CLI Standalone Build Script")
println("=================================")

println("Activating project environment...")
Pkg.activate(@__DIR__)

println("Instantiating dependencies...")
Pkg.instantiate()

println("Creating standalone executable...")

try
    # Create the executable
    create_app(
        ".",
        "safd-cli-app";
        executables = ["safd-cli" => "julia_main"],
        force = true,
        filter_stdlibs = false,
        include_lazy_artifacts = true
    )
    println("✓ Standalone executable created successfully")
catch e
    println("✗ Failed to create standalone executable: $e")
    exit(1)
end
