module JuliaAstroDocs

using ASDF
import YAML
using Dates: Date

# Just use the underlying `OrderedDict` storing our ecosystem data
ecosystem() = delete!(load(joinpath(dirname(@__DIR__), "ecosystem.asdf")).metadata, "asdf_library")

include("ecosystem.jl")
include("comparison.jl")
include("case_studies.jl")

end # module
