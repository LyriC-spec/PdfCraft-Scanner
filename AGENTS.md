# PdfCraft Scanner build repository

This repository contains source patches and release orchestration, not a second PDF implementation.
Materialize the pinned upstream source with `python scripts/materialize.py` before working on it.
Preserve provenance, MIT/Apache notices and the source project's asset policy. Never publish
private documents, credentials, signing keys, application state or unreviewed private infrastructure.
The upstream ArtCraft trademark assets are removed from materialized modified builds.

Michael explicitly authorized this fork's GitHub build, upstream-watch and signed-release workflows.
The source project's restrictions on modifying its upstream CI are not a prohibition on this separate
release repository. Product changes and build helpers remain safe Rust; the existing isolated TWAIN
FFI helper is the locally approved exception, not an assertion of upstream maintainer approval.

Run targeted tests and strict Clippy for changed crates, formatting, layers, assets, parity and Web checks.
Publish only checked artifacts with a matching signed manifest. Do not silently merge a new upstream
version or treat fake-scanner tests as physical device qualification. Keep source versions and known
limitations explicit. No secret is needed in GitHub build jobs. The publication job receives only a
signed release envelope and the short-lived token scoped to this repository.

