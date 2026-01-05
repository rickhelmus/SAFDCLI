#!/bin/bash

# Script to create standalone SAFD CLI executable
# This script handles the complete build process

echo "SAFD CLI Standalone Build Process"
echo "================================="

# Check if Julia is installed
if ! command -v julia &> /dev/null; then
    echo "Error: Julia is not installed. Please install Julia 1.10+ first."
    echo "Download from: https://julialang.org/downloads/"
    exit 1
fi

# Check Julia version
JULIA_VERSION=$(julia --version | grep -oP '\d+\.\d+')
REQUIRED_VERSION="1.10"

export JULIA_CPU_THREADS=1 # avoid OOM

if [[ "$(printf '%s\n' "$REQUIRED_VERSION" "$JULIA_VERSION" | sort -V | head -n1)" != "$REQUIRED_VERSION" ]]; then
    echo "Error: Julia version $JULIA_VERSION is too old. Required: $REQUIRED_VERSION+"
    exit 1
fi

echo "✓ Julia $JULIA_VERSION found"

# Install PackageCompiler if not already installed
echo "Installing PackageCompiler..."
julia -e 'using Pkg; Pkg.add("PackageCompiler")'

# Run the build script
echo "Running build script..."
julia build_standalone.jl

# Check if build was successful
if [ $? -eq 0 ]; then
    echo
    echo "Build completed successfully!"
    echo "Standalone executable is available in: dist/safd-cli"
    echo
    echo "To test the standalone version:"
    echo "  ./dist/safd-cli --help"
else
    echo "Build failed. See error messages above."
    exit 1
fi
