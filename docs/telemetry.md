# Sharing reports: design (no upload code exists yet)

This page is the design that any upload or auto-issue code must follow. Today the scanner writes a
JSON file on your own computer and sends nothing anywhere.

## Rules

1. **Off unless you turn it on.** Sharing is never on by default. Each share is a separate choice;
   there is no "always send" setting.
2. **You see exactly what is sent.** Before anything leaves your computer, the tool shows the full
   JSON that will be sent, and nothing else is added after you approve it.
3. **No personal or identifying information, ever.** The scanner never collects it under any
   setting (see [scanner/README.md](../scanner/README.md)). The sharing step adds none either: no
   account name, computer name, network address, serial number, path, or contact detail. The
   static check `scripts/check-scanner-privacy.py` guards the scanner side.
4. **No secrets in the client.** The scanner and any tool that ships to users never carries a
   token, key or password. Opening an issue from the client with a token is not allowed.
5. **Simple first.** The first version only builds a prefilled "new issue" link (or tells you which
   file to attach) and opens it in your browser. You review it and submit it yourself, under your
   own account, or not at all.
6. **A relay only with its own review.** If a server-side relay is ever added (so people without an
   account can share), it must: accept only the reviewed JSON shape, store no network addresses or
   request logs that tie a report to a person, hold its own credentials on the server only, and
   get its own privacy review before it goes live.
7. **Removal on request.** A shared report can be removed by asking in the report's issue or through
   the private route in SECURITY.md. Removal requests are handled without asking why.

## What a shared report contains

Only the fields listed in `scanner/schema/inventory.schema.json` (which rejects unknown fields),
plus the compatibility results the engine adds once it exists. Nothing is added by the sharing
step.

## Before any upload code is merged

- This page is updated to match what the code does.
- The privacy check covers the new code.
- The README says plainly what is sent and when.
