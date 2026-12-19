# Scanner integration proposal for upstream

Prepared as a possible follow-up to [PdfCraft issue #7366](https://github.com/storytold/pdfcraft/issues/7366). This text has not been posted to the upstream issue.

Hi, I have published a Windows scanner implementation that may be useful for this request:

https://github.com/LyriC-spec/PdfCraft-Scanner

The reviewed baseline is PdfCraft 0.18.2. The public repository pins the upstream and translation commits and publishes the complete source changes in `patches/scanner.patch`. It is not yet a port to 0.23.2 or current upstream, so this is a code proposal for discussion rather than a merge-ready upstream change.

The scanner work includes:

- WIA plus separate 32-bit and 64-bit TWAIN helper processes.
- Device selection, resolution, colour, paper size, flatbed, feeder and duplex.
- An automatic source option that checks feeder paper status before each batch and uses the flatbed when the feeder is empty.
- Asking for additional pages or batches, creating a PDF or appending to an existing document, and retaining pages already received when a later transfer fails.
- Shared engine/automation entry points and tests with synthetic scanner servers.

Brother MFC-L2960DW LAN hardware checks covered WIA/TWAIN feeder acquisition, TWAIN duplex and automatic TWAIN flatbed selection with an empty feeder. WIA duplex, physical 64-bit TWAIN devices and automatic selection of a loaded feeder remain unqualified. The Brother TWAIN driver returned approximately 204 × 291 mm despite an A4 request.

The TWAIN FFI is isolated in its helper process. Its local owner's approval does not constitute upstream approval of an exception to the unsafe-code policy; that design would need your review. Provenance and MIT/Apache notices for the earlier scanner work are preserved. No Adobe assets or private test documents are included.

The repository also contains distribution-specific installer and update code. Those parts should be reviewed separately from any upstream scanner integration: the fork's update repository, public key and release policy are not proposed as upstream defaults.

Would this approach be useful, and which part would you prefer as the first focused contribution?
