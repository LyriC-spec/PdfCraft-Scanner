# Scanner integration proposal for upstream

A [short comment](scanner-issue-comment.md) was [posted by LyriC-spec](https://github.com/storytold/pdfcraft/issues/7366#issuecomment-7886740335) on 20 December 2026 in the existing issue #7366.

Prepared as a possible follow-up to [PdfCraft issue #7366](https://github.com/storytold/pdfcraft/issues/7366),
[TWAIN PR #8173](https://github.com/storytold/pdfcraft/pull/8173) and
[scanner UI PR #9274](https://github.com/storytold/pdfcraft/pull/9274).
This longer document provides background for the posted comment and offers
coordination with the existing contributors.

Hi, I have published a Windows scanner implementation that may be useful for this request:

https://github.com/LyriC-spec/PdfCraft-Scanner

The public fork now contains a port to the official PdfCraft 0.23.2 release, with
typed DialogHost integration and the current shared UI controls. It pins the upstream,
translation and font commits and publishes its source changes in `patches/scanner.patch`.
Scanner 0.23.2.1 has completed Windows build and installer qualification:
117 targeted native tests, four release-policy tests, independent verification
of all 39 package files, and installation/update/restart acceptance passed.
The published 0.18.2.3 installer was upgraded using its original helper, with
existing settings retained and imported. Evidence: [build](https://github.com/LyriC-spec/PdfCraft-Scanner/actions/runs/50556364783)
and [Windows acceptance/release](https://github.com/LyriC-spec/PdfCraft-Scanner/actions/runs/50572338176).
This targets the stable release rather than current upstream main; the complete
fork patch still needs adaptation for an upstream contribution.

The scanner work includes:

- WIA plus separate 32-bit and 64-bit TWAIN helper processes.
- Device selection, resolution, colour, paper size, flatbed, feeder and duplex.
- An automatic source option that checks feeder paper status before each batch and uses the flatbed when the feeder is empty.
- Asking for additional pages or batches, creating a PDF or appending to an existing document, and retaining pages already received when a later transfer fails.
- Shared engine/automation entry points and tests with synthetic scanner servers.

I saw the ongoing TWAIN and scanner UI work in #8173 and #9274. Would one focused
part of this implementation help those efforts, for example the isolated 32-bit
TWAIN helper, repeat-batch/append behavior, or the fake-device regression tests?
I would adapt a small contribution to the agreed shared scanner contract rather
than introduce another competing UI or protocol abstraction.

Earlier Brother MFC-L2960DW LAN hardware checks covered WIA/TWAIN feeder acquisition, TWAIN duplex and automatic TWAIN flatbed selection with an empty feeder. These checks predate the 0.23.2 port. WIA duplex, physical 64-bit TWAIN devices and automatic selection of a loaded feeder remain unqualified. The Brother TWAIN driver returned approximately 204 × 291 mm despite an A4 request.

The TWAIN FFI is isolated in its helper process. Its local owner's approval does not constitute upstream approval of an exception to the unsafe-code policy; that design would need your review. Provenance and MIT/Apache notices for the earlier scanner work are preserved. No Adobe assets or private test documents are included.

The repository also contains distribution-specific installer and update code. Those parts should be reviewed separately from any upstream scanner integration: the fork's update repository, public key and release policy are not proposed as upstream defaults.

Which part would you prefer as a first focused contribution, and who should it be
coordinated with?

