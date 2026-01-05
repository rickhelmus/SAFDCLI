# SAFD CLI Standalone Guide

## Overview

This guide explains how to build and use the standalone version of SAFD CLI. The standalone version allows users to run SAFD CLI without installing Julia or managing package dependencies.

## What is Standalone Mode?

The standalone version of SAFD CLI is a self-contained executable that includes:

- **Julia Runtime**: Embedded Julia interpreter
- **All Dependencies**: SAFD.jl, MS_Import.jl, and all required packages
- **System Image**: Pre-compiled version of all Julia code
- **Wrapper Script**: User-friendly interface

## Benefits of Standalone Version

### For End Users

- **No Julia Installation Required**: Run SAFD CLI on systems without Julia
- **Easy Deployment**: Copy a single file and run it
- **Consistent Environment**: No dependency conflicts
- **Portable**: Works across different systems (when built for the same platform)

### For Developers

- **Simplified Distribution**: Share a single binary file
- **Version Control**: Bundle specific versions of all dependencies
- **Reproducible Results**: Same environment for all users
- **Easier Support**: Reduce "it works on my machine" issues

## Building the Standalone Version

### Prerequisites

To **build** the standalone version, you need:

- **Julia 1.10+** installed on your build machine
- **Internet connection** to download dependencies
- **PackageCompiler.jl** (will be installed automatically)

### Build Process

1. **Clone the repository** (if you haven't already):
   ```bash
   git clone https://github.com/your-repo/SAFD_CLI.git
   cd SAFD_CLI
   ```

2. **Make the build script executable**:
   ```bash
   chmod +x create_standalone.sh
   ```

3. **Run the build process**:
   ```bash
   ./create_standalone.sh
   ```

### Build Output

The build process creates:

- `dist/safd-cli` - The standalone executable
- `dist/README.md` - Documentation
- `SAFDCLI.so` - System image (used during build)

## Using the Standalone Version

### Basic Usage

The standalone version works exactly like the development version:

```bash
# Show help
./dist/safd-cli --help

# Process a single file
./dist/safd-cli process sample.mzXML --output-dir results/

# Batch processing
./dist/safd-cli batch /path/to/files/ --verbose
```

### Installation Options

#### Option 1: Run from Current Directory

```bash
./dist/safd-cli [arguments]
```

#### Option 2: Install System-Wide

```bash
sudo cp dist/safd-cli /usr/local/bin/
safd-cli [arguments]
```

#### Option 3: Add to PATH

```bash
export PATH="/path/to/SAFD_CLI/dist:$PATH"
safd-cli [arguments]
```

## Technical Details

### How It Works

1. **System Image**: `SAFDCLI.so` contains pre-compiled versions of all Julia packages
2. **Julia Runtime**: The executable bundles the Julia interpreter
3. **Wrapper Script**: `safd-cli-standalone` handles the execution environment

### Build Process Steps

1. **Activate Project**: Sets up the Julia environment
2. **Instantiate Dependencies**: Downloads and installs all required packages
3. **Create System Image**: Compiles all packages into a single `.so` file
4. **Create Executable**: Bundles Julia runtime with the system image
5. **Package Distribution**: Creates the final distribution package

### Platform Support

The standalone version supports:

- **Linux** (x86_64, aarch64)
- **macOS** (x86_64, arm64)
- **Windows** (x86_64)

**Note**: You need to build on each target platform to create platform-specific binaries.

## Troubleshooting

### Common Build Issues

#### "Julia not found"

**Solution**: Install Julia 1.10+ from [julialang.org](https://julialang.org/downloads/)

#### "PackageCompiler not found"

**Solution**: The build script will install it automatically, or install manually:
```julia
using Pkg
Pkg.add("PackageCompiler")
```

#### "Build fails with memory errors"

**Solution**: Increase system memory or use a machine with more RAM

#### "Permission denied" when running executable

**Solution**: Make the executable executable:
```bash
chmod +x dist/safd-cli
```

### Common Runtime Issues

#### "Error loading system image"

**Solution**: The system image file (`SAFDCLI.so`) must be in the same directory as the executable

#### "GLIBC version too old"

**Solution**: Build on an older system or use a compatible Linux distribution

#### "File not found" errors

**Solution**: Check that input files exist and are accessible

## Advanced Usage

### Cross-Compilation

To build for different platforms, use Docker:

```bash
# Build for Linux from macOS/Windows
docker run -v $(pwd):/app -w /app julia:1.10 ./create_standalone.sh
```

### Custom Builds

Modify `build_standalone.jl` to:

- Change included packages
- Adjust compilation options
- Customize the distribution package

### Debugging

To debug the standalone version:

```bash
# Run with verbose output
./dist/safd-cli process sample.mzXML --verbose

# Check Julia version used
./dist/safd-cli --version
```

## Comparison: Development vs Standalone

| Feature | Development Version | Standalone Version |
|---------|---------------------|--------------------|
| Julia Required | Yes | No |
| Build Required | No | Yes (once) |
| File Size | Small | Large (~50-100MB) |
| Dependencies | Manual management | Bundled |
| Portability | Requires Julia setup | Self-contained |
| Performance | Same | Same |
| Debugging | Easier | Harder |

## Best Practices

### For Builders

1. **Build on Target Platform**: Create binaries for each target OS/architecture
2. **Test Thoroughly**: Verify the standalone version works with your data
3. **Document Version**: Include build information with distributed binaries
4. **Clean Builds**: Start with fresh environment for reproducible builds

### For Users

1. **Check Compatibility**: Use the correct binary for your system
2. **Verify Integrity**: Check file hashes if downloading pre-built binaries
3. **Backup Data**: Always backup input files before processing
4. **Monitor Resources**: Standalone version may use more memory

## Future Enhancements

Potential improvements for future versions:

- **Smaller Binaries**: Use more aggressive compilation options
- **Static Linking**: Eliminate external dependencies
- **Automatic Updates**: Built-in update mechanism
- **Container Images**: Official Docker images
- **Windows Installer**: MSI package for Windows users

## Support

For issues with the standalone version:

1. **Check Documentation**: Review this guide and README.md
2. **Test Development Version**: Verify the issue exists in both versions
3. **Provide Details**: Include OS, build method, and error messages
4. **Create Issue**: Report problems in the GitHub repository

## Conclusion

The standalone version of SAFD CLI provides a convenient way to distribute and use the tool without requiring Julia installation. It maintains full functionality while simplifying deployment and usage for end users.

For most users, the standalone version is recommended for its ease of use and portability.
