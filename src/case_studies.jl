const CASE_STUDIES_SRC = joinpath(dirname(@__DIR__), "docs", "case_studies")
const CASE_STUDIES_OUT = joinpath(dirname(@__DIR__), "docs", "src", "case_studies")

"""
    page_case_studies(; src = CASE_STUDIES_SRC, out = CASE_STUDIES_OUT)

Render the case studies gallery (`out/index.md`) and one page per case study from `src`.
"""
function page_case_studies(; src = CASE_STUDIES_SRC, out = CASE_STUDIES_OUT)
    rm(out; recursive = true, force = true)
    gallery = IOBuffer()
    for section in ordered_entries(src, isdir)
        section_dir = joinpath(src, section)
        title = get(read_config(section_dir), "title", default_title(section))
        print(gallery, "## ", title, "\n\n")
        print(gallery, "```@raw html\n<div class=\"transition-grid-card-section\">\n```\n\n")
        for file in ordered_entries(section_dir, p -> isfile(p) && endswith(p, ".md"))
            card = write_case_study(joinpath(section_dir, file), joinpath(out, section, file))
            print(gallery, card_markdown(card))
        end
        print(gallery, "```@raw html\n</div>\n```\n\n")
    end
    template = joinpath(src, "index.md")
    index = joinpath(out, "index.md")
    write(index, edit_url(template, index),
        replace(read(template, String), "{{{democards}}}" => String(take!(gallery))))
    return nothing
end

# Entries of `dir` in its `config.json` order, else case-insensitive alphabetical
function ordered_entries(dir, keep)
    entries = filter(e -> keep(joinpath(dir, e)), readdir(dir))
    order = get(read_config(dir), "order", nothing)
    isnothing(order) && return sort(entries; by = lowercase)
    if Set(order) != Set(entries)
        throw(ArgumentError("""
            `order` in $(joinpath(dir, "config.json")) must list exactly the entries in that folder.
              Missing: $(join(setdiff(entries, order), ", "))
              Unknown: $(join(setdiff(order, entries), ", "))"""))
    end
    return order
end

function read_config(dir)
    f = joinpath(dir, "config.json")
    return isfile(f) ? JSON.parsefile(f) : Dict{String, Any}()
end

default_title(stem) = strip(replace(uppercasefirst(stem), r"[_-]" => " "))

function split_frontmatter(text)
    m = match(r"\A\s*---\R(.*?)\R---[ \t]*\R?"s, text)
    isnothing(m) && return Dict{String, Any}(), text
    return something(YAML.load(m[1]), Dict{String, Any}()), chopprefix(text, m.match)
end

edit_url(src, out) = "```@meta\nEditURL = \"$(relpath(src, dirname(out)))\"\n```\n\n"

# Front matter keys follow DemoCards.jl so existing case studies carry over unchanged
function write_case_study(src, out)
    meta, body = split_frontmatter(read(src, String))
    stem = splitext(basename(src))[1]
    id = string(get(meta, "id", stem))
    title = string(get(meta, "title", default_title(stem)))
    cover = get(meta, "cover") do
        m = match(r"^\s*!\[[^\]]*\]\((\S+)\)"m, body)
        isnothing(m) ? nothing : m[1]
    end
    if isnothing(cover)
        cover = "../assets/logo.svg"
    elseif !startswith(cover, r"https?://")
        # Covers render on the index page, where paths relative to the case study would break
        throw(ArgumentError("cover image in $src must be an http(s) URL, got $cover"))
    end

    authors = join(filter(!isempty, strip.(split(get(meta, "author", ""), ';'))), ", ")
    byline = [isempty(authors) ? "" : "By " * authors, string(get(meta, "date", ""))]
    byline = join(filter(!isempty, byline), " · ")

    mkpath(dirname(out))
    open(out, "w") do io
        print(io, edit_url(src, out), "# [", title, "](@id ", id, ")\n\n")
        isempty(byline) || print(io, "*", byline, "*\n\n")
        print(io, body)
    end

    return (; id, title, cover,
        description = string(get(meta, "description", title)))
end

# Markup from DemoCards.jl's `transitiongrid` theme, styled by `assets/case_studies.css`
card_markdown(c) = """
    ```@raw html
    <div class="card transition-grid-card">
    <div class="transition-grid-card-cover" style="background-image: url('$(c.cover)')">
    <div class="transition-grid-card-description">
    ```
    $(c.description)
    ```@raw html
    </div>
    ```
    [](@ref $(c.id))
    ```@raw html
    </div>
    <div class="transition-grid-card-text">
    ```

    [$(c.title)](@ref $(c.id))

    ```@raw html
    </div>
    </div>
    ```

    """
