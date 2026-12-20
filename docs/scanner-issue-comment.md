Hi, I'd like to support this request and offer code from our public [PdfCraft Scanner fork](https://github.com/LyriC-spec/PdfCraft-Scanner).

It provides:

- WIA and isolated 32-bit/64-bit TWAIN helper processes.
- Scanner selection, DPI, colour mode, paper size, flatbed, feeder and duplex.
- Automatic feeder/flatbed selection based on paper status before each batch.
- Asking for more pages or batches, creating a PDF or appending to an existing one, and retaining pages when a later transfer fails.
- Engine/automation entry points and fake-device regression tests.

[Scanner 0.23.2.1](https://github.com/LyriC-spec/PdfCraft-Scanner/releases/tag/scanner-v0.23.2.1) is based on the official PdfCraft 0.23.2 release. Its [Windows build and 117 targeted native tests passed](https://github.com/LyriC-spec/PdfCraft-Scanner/actions/runs/50556364783). Earlier Brother hardware checks covered WIA/TWAIN feeder scans, TWAIN duplex and automatic flatbed selection with an empty feeder; those checks predate this port.

With #8173 and #9274 already in progress, would a focused contribution such as the isolated 32-bit TWAIN helper, automatic source selection, or repeat-batch/append tests help? The [source patch](https://github.com/LyriC-spec/PdfCraft-Scanner/blob/main/patches/scanner.patch) targets the stable release and needs adaptation to current upstream main and your shared scanner contract.

The native TWAIN FFI requires maintainer review under your unsafe-code policy. MIT/Apache provenance is preserved. The fork's installer and update channel are separate from the proposed scanner contribution.

Which part would be most useful to integrate first?

