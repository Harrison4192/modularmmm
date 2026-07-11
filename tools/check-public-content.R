#!/usr/bin/env Rscript

# A dependency-free guardrail for a public package repository. It deliberately
# checks broad risk classes instead of storing organization-specific terms.

args <- commandArgs(trailingOnly = TRUE)
root <- if (length(args)) args[[1L]] else "."
root <- normalizePath(root, winslash = "/", mustWork = TRUE)

all_files <- list.files(
  root,
  all.files = TRUE,
  full.names = TRUE,
  recursive = TRUE,
  include.dirs = FALSE,
  no.. = TRUE
)

relative <- substring(all_files, nchar(root) + 2L)
ignored <- grepl(
  "(^|/)(\\.git|\\.Rcheck|renv/library|packrat/lib)(/|$)",
  relative
)
all_files <- all_files[!ignored]
relative <- relative[!ignored]

blocked_files <- grepl(
  paste0(
    "(^|/)(\\.playwright-cli|node_modules)(/|$)|",
    "(^|/)\\.DS_Store$|",
    "(^|/)(\\.RData|\\.Rhistory|\\.Renviron|\\.env([.][^/]*)?|",
    "id_rsa|id_ed25519|\\.netrc|\\.npmrc|\\.pypirc|\\.git-credentials)$|",
    "(^|/)\\.aws/credentials$|",
    "\\.(xlsx?|xlsm|docx|pptx|pdf|key|sqlite3?|db|rds|rda|rdata|",
    "parquet|feather|sav|sas7bdat|pem|p12|pfx|der|crt|zip|7z)$"
  ),
  relative,
  ignore.case = TRUE
)

issues <- if (any(blocked_files)) {
  paste0(relative[blocked_files], ": blocked private-data or artifact type")
} else {
  character()
}

text_files <- grepl(
  paste0(
    "(^|/)(DESCRIPTION|NAMESPACE|LICENSE|Makefile|Dockerfile|",
    "\\.Rbuildignore|\\.gitignore)$|",
    "\\.(R|Rd|Rmd|Rnw|qmd|md|ya?ml|json|ndjson|html?|css|txt|log|tex|bib|cff|",
    "csv|tsv|sh|bash|zsh|toml|ini|conf|sql|py|js|ts)$"
  ),
  relative,
  ignore.case = TRUE
)
text_files[relative == "tools/check-public-content.R"] <- FALSE

patterns <- c(
  "local absolute home path" = paste0(
    "(^|[[:space:]'\"=(])(/Users/[^/[:space:]]+|/home/[^/[:space:]]+|",
    "[A-Za-z]:[/\\\\]Users[/\\\\][^/\\\\[:space:]]+)"
  ),
  "private key material" = "-----BEGIN ([A-Z ]+ )?PRIVATE KEY-----",
  "common access-token prefix" = paste0(
    "(gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|",
    "(AKIA|ASIA)[0-9A-Z]{16}|sk-[A-Za-z0-9_-]{20,}|",
    "[sr]k_live_[A-Za-z0-9]{16,}|xox[baprs]-[A-Za-z0-9-]{10,}|",
    "AIza[0-9A-Za-z_-]{30,}|npm_[A-Za-z0-9]{20,}|",
    "hf_[A-Za-z0-9]{20,}|gsk_[A-Za-z0-9]{20,}|",
    "glpat-[A-Za-z0-9_-]{20,})"
  ),
  "credential assignment" = paste0(
    "(?i)(password|passwd|api[_-]?key|access[_-]?token|client[_-]?secret)",
    "[[:space:]]*[:=][[:space:]]*['\"]",
    "(?!YOUR_|REPLACE_|EXAMPLE|CHANGEME|NOT[-_]?REQUIRED|DUMMY)",
    "[^'\"]{8,}"
  )
)

for (i in which(text_files)) {
  lines <- readLines(all_files[[i]], warn = FALSE, encoding = "UTF-8")
  for (label in names(patterns)) {
    hits <- grep(patterns[[label]], lines, perl = TRUE)
    if (length(hits)) {
      issues <- c(
        issues,
        sprintf("%s:%d: %s", relative[[i]], hits, label)
      )
    }
  }
}

if (length(issues)) {
  cat("Public-content check failed:\n", paste0("- ", issues, collapse = "\n"), "\n", sep = "")
  quit(status = 1L)
}

cat(sprintf("Public-content check passed for %d files.\n", length(all_files)))
