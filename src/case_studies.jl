const CASE_STUDIES_SRC = joinpath(dirname(@__DIR__), "docs", "case_studies")
const CASE_STUDIES_OUT = joinpath(dirname(@__DIR__), "docs", "src", "case_studies")

"""
    page_case_studies(; src = CASE_STUDIES_SRC, out = CASE_STUDIES_OUT)

Render the case studies gallery (`out/index.md`) and one page per case study from `src`.
Each section folder's cards replace its `{{{folder}}}` placeholder in `src/index.md`.
"""
function page_case_studies(; src = CASE_STUDIES_SRC, out = CASE_STUDIES_OUT)
    rm(out; recursive = true, force = true)
    mkpath(out)
    template = joinpath(src, "index.md")
    index = read(template, String)

    sections = filter(d -> isdir(joinpath(src, d)), readdir(src))
    placeholders = [m[1] for m in eachmatch(r"\{\{\{(\w+)\}\}\}", index)]
    if !issetequal(sections, placeholders)
        throw(ArgumentError("""
            $template needs a `{{{folder}}}` placeholder for each section folder.
              Missing: $(join(setdiff(sections, placeholders), ", "))
              Unknown: $(join(setdiff(placeholders, sections), ", "))"""))
    end

    for section in sections
        dir = joinpath(src, section)
        cards = [write_case_study(joinpath(dir, f), joinpath(out, section, f))
                 for f in readdir(dir) if endswith(f, ".md")]
        # Newest first; `sort!` is stable, so ties keep `readdir`'s alphabetical order
        sort!(cards; by = c -> c.date, rev = true)
        index = replace(index, "{{{$section}}}" => gallery_markdown(section, cards))
    end

    write(joinpath(out, "index.md"), edit_url(template, joinpath(out, "index.md")), index)
    return nothing
end

function split_frontmatter(text)
    m = match(r"\A\s*---\R(.*?)\R---[ \t]*\R?"s, text)
    isnothing(m) && return Dict{String, Any}(), text
    return something(YAML.load(m[1]), Dict{String, Any}()), chopprefix(text, m.match)
end

required(meta, key, src) =
    get(() -> throw(ArgumentError("$src is missing `$key` in its front matter")), meta, key)

edit_url(src, out) = "```@meta\nEditURL = \"$(relpath(src, dirname(out)))\"\n```\n\n"

function write_case_study(src, out)
    meta, body = split_frontmatter(read(src, String))
    title = string(required(meta, "title", src))
    date = Date(string(required(meta, "date", src)))
    # The cover renders on the index page, where paths relative to the case study would break
    m = match(r"^\s*!\[[^\]]*\]\((\S+)\)"m, body)
    if isnothing(m) || !startswith(m[1], r"https?://")
        throw(ArgumentError("the first image in $src is its card cover and must be an http(s) URL"))
    end

    authors = filter(!isempty, strip.(split(get(meta, "author", ""), ';')))
    byline = isempty(authors) ? string(date) : "By $(join(authors, ", ")) · $date"

    mkpath(dirname(out))
    write(out, edit_url(src, out), "# ", title, "\n\n*", byline, "*\n\n", body)

    return (; file = basename(src), title, date, cover = m[1],
        description = string(get(meta, "description", title)))
end

gallery_markdown(section, cards) = string(
    "```@raw html\n<div class=\"transition-grid-card-section\">\n```\n\n",
    (card_markdown("$section/$(c.file)", c) for c in cards)...,
    "```@raw html\n</div>\n```",
)

# Markup from DemoCards.jl's `transitiongrid` theme, styled by `assets/case_studies.css`
card_markdown(link, c) = """
    ```@raw html
    <div class="card transition-grid-card">
    <div class="transition-grid-card-cover" style="background-image: url('$(c.cover)')">
    <div class="transition-grid-card-description">
    ```
    $(c.description)
    ```@raw html
    </div>
    ```
    []($link)
    ```@raw html
    </div>
    <div class="transition-grid-card-text">
    ```

    [$(c.title)]($link)

    ```@raw html
    </div>
    </div>
    ```

    """
