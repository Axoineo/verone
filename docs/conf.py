# Sphinx configuration for the Verone documentation.
# The docs are written in Markdown and read by MyST.
# Built on Read the Docs from ../.readthedocs.yaml.

project = "Verone"
author = "Verone contributors"
copyright = "2026, Verone contributors"

extensions = ["myst_parser", "sphinxcontrib.mermaid"]

# Turn ```mermaid code blocks into diagrams.
myst_fence_as_directive = ["mermaid"]

source_suffix = {".md": "markdown"}
root_doc = "index"

# Files that are not pages of the site.
# README.md is pulled into index.md, so it is not built as a page of its own.
exclude_patterns = ["_build", "README.md", "brand/terminal", "requirements.txt"]

myst_enable_extensions = ["colon_fence", "deflist", "linkify"]
myst_heading_anchors = 3

html_theme = "furo"
html_title = "Verone"
html_logo = "brand/verone-icon.svg"
html_favicon = "brand/verone.ico"
