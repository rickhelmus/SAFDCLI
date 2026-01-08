using Pkg
Pkg.activate(".")

using Test
using SAFDCLI
using SAFD
using DataFrames

# Locate test chromatogram provided by the SAFD package
const test_chrom_file = normpath(joinpath(dirname(pathof(SAFD)), "..", "test", "test_chrom.mzXML"))

@testset "Argument parsing" begin
    params = SAFDCLI.parse_args(["process", test_chrom_file, "--mz-range", "100", "500", "-v"])
    @test params[:command] == "process"
    @test params[:input_path] == test_chrom_file
    @test params[:mz_range] == [100.0, 500.0]
    @test params[:verbose] == true
end

@testset "Input validation" begin
    @test isfile(test_chrom_file)
    params = Dict{Symbol, Any}(deepcopy(SAFDCLI.DEFAULT_PARAMS))
    @test SAFDCLI.validate_inputs(test_chrom_file, params, false) == true
end

@testset "Single-file processing (basic)" begin
    params = Dict{Symbol, Any}(deepcopy(SAFDCLI.DEFAULT_PARAMS))
    # Use a temporary output directory to avoid modifying repo
    params[:output_dir] = mktempdir()
    params[:verbose] = false
    params[:use_s3d] = true
    params[:componentize] = false
    params[:mz_range] = [0.0, 380.0]

    rep_table, final_table = SAFDCLI.run_safd(test_chrom_file, params)
    @test isa(final_table, DataFrame)
end

@testset "Single-file processing (componentize enabled)" begin
    params = Dict{Symbol, Any}(deepcopy(SAFDCLI.DEFAULT_PARAMS))
    # Use a temporary output directory to avoid modifying repo
    params[:output_dir] = mktempdir()
    params[:verbose] = false
    params[:use_s3d] = true
    params[:componentize] = true
    params[:mz_range] = [0.0, 380.0]

    rep_table, final_table = SAFDCLI.run_safd(test_chrom_file, params)
    @test isa(final_table, DataFrame)
end
