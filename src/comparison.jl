stake! = String ∘ take!

package_row((name, p)) = """
  <tr>
    <td><a href="$(p["repo"])">$(display_name(name, p))</a></td>
    <td>$(p["tagline"])</td>
  </tr>
"""

function package_section(t, astropy_module, astropy_url)
    io = IOBuffer()
    t_astropy = [
        name => p
        for (highlevel, sublevels) in t
            for (sublevel, packages) in sublevels
                for (name, p) in packages
                    if astropy_module in p["astropy"]
    ]
    write(io, """
      <tr>
        <td rowspan=$(length(t_astropy)+1)>
          <a href="$(astropy_url)"><code>$(astropy_module)</code></a>
       </td>
      </tr>
    """)

    for p in t_astropy
      write(io, package_row(p))
    end

    stake!(io)
end

function package_table(t, modules)
    sections = join(package_section(t, name, url) * "\n" for (name, url) in modules)
    return """
    ```@raw html
    <table class="compare">
      <thead>
        <tr>
          <th>Python</th>
          <th>Julia</th>
          <th>Description</th>
        </tr>
      </thead>
      <tbody>

    $(sections)  </tbody>
    </table>
    ```
    """
end

const DATA_STRUCTURES = [
    "astropy.constants" => "https://docs.astropy.org/en/stable/constants/index.html",
    "astropy.units" => "https://docs.astropy.org/en/stable/units/index.html",
    "astropy.nddata" => "https://docs.astropy.org/en/stable/nddata/index.html",
    "astropy.table" => "https://docs.astropy.org/en/stable/table/index.html",
    "astropy.time" => "https://docs.astropy.org/en/stable/time/index.html",
    "astropy.timeseries" => "https://docs.astropy.org/en/stable/timeseries/index.html",
    "astropy.coordinates" => "https://docs.astropy.org/en/stable/coordinates/index.html",
    "astropy.wcs" => "https://docs.astropy.org/en/stable/wcs/index.html",
    "astropy.modeling" => "https://docs.astropy.org/en/stable/modeling/index.html",
    "astropy.uncertainty" => "https://docs.astropy.org/en/stable/uncertainty/index.html",
]

const FILES_IO = [
    "astropy.io.fits" => "https://docs.astropy.org/en/stable/io/fits/index.html",
    "astropy.io.ascii" => "https://docs.astropy.org/en/stable/io/ascii/index.html",
    "astropy.io.votable" => "https://docs.astropy.org/en/stable/io/votable/index.html",
    "astropy.samp" => "https://docs.astropy.org/en/stable/samp/index.html",
]

const COMPUTATIONS = [
    "astropy.cosmology" => "https://docs.astropy.org/en/stable/cosmology/index.html",
    "astropy.convolution" => "https://docs.astropy.org/en/stable/convolution/index.html",
    "astropy.utils.iers" => "https://docs.astropy.org/en/stable/utils/iers.html",
    "astropy.visualization" => "https://docs.astropy.org/en/stable/visualization/index.html",
    "astropy.stats" => "https://docs.astropy.org/en/stable/stats/index.html",
]

const COORDINATED = [
    "asdf-astropy" => "https://asdf-astropy.readthedocs.io/en/latest/",
    "astropy-healpix" => "https://astropy-healpix.readthedocs.io/",
    "astroquery" => "https://astroquery.readthedocs.io/",
    "ccdproc" => "https://ccdproc.readthedocs.io/",
    "photutils" => "https://photutils.readthedocs.io/",
    "regions" => "https://astropy-regions.readthedocs.io/",
    "reproject" => "https://reproject.readthedocs.io/",
    "specreduce" => "https://specreduce.readthedocs.io/",
    "specutils" => "https://specutils.readthedocs.io/",
]

function page_compare(t)
    fpath = joinpath(dirname(@__DIR__), "docs", "src", "comparison.md")

    open(fpath, "w") do io
        write(io, """
        # Comparison with Astropy

        We highlight some of the major packages in Python's `astropy` ecosystem and their corresponding implementations in the Julia ecosystem. This is an actively evolving document, and suggested additions are welcomed.

        !!! note "Affiliated/coordinated packages in Julia"
            While there is a clear demarcation between core, coordinated, and affiliated packages in Python, this is not really the case in Julia. Composability is a [core feature](https://julialang.org/) of the language, allowing for interactions between packages to occur fairly naturally.

        ## Astropy [core packages](https://docs.astropy.org/en/stable/index_user_docs.html)

        ### Data structures and transformations

        $(package_table(t, DATA_STRUCTURES))
        ### Files, I/O, and Communication

        $(package_table(t, FILES_IO))
        ### Computations and Utilities

        $(package_table(t, COMPUTATIONS))
        ## Astropy [coordinated packages](https://www.astropy.org/affiliated/#coordinated-package-list)

        $(package_table(t, COORDINATED))""")
    end
end
